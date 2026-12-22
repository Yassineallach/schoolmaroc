// levelsmith: checks, traces and searches for Tuckbox levels.
//   levelsmith check FILE...            solve every level, print length and what it needs
//   levelsmith stamp FILE               rewrite FILE with fresh shortest solutions
//   levelsmith trace FILE...            random play dump used by tests/run_tests.gd
//   levelsmith make RECIPES NAME COUNT SECONDS SEED [MIN MAX]
#include <chrono>
#include <cmath>
#include <iomanip>
#include <random>
#include <set>
#include <thread>
#include <mutex>

#include "engine.hpp"

using namespace std;
using Rng = mt19937;
static int pick(Rng& g, int n) { return (int)(g() % (uint32_t)n); }

static const char* NEEDS[] = {"enter", "boxenter", "exit", "boxexit", "eat", "inf", "eps", "heavy"};
static Rules without(const string& k) {
  Rules r;
  if (k == "enter") r.playerEnter = false;
  if (k == "boxenter") r.boxEnter = false;
  if (k == "exit") r.playerExit = false;
  if (k == "boxexit") r.boxExit = false;
  if (k == "eat") r.eat = false;
  if (k == "inf") r.inf = false;
  if (k == "eps") r.eps = false;
  if (k == "heavy") r.heavy = false;
  return r;
}
// 1 needed, 0 avoidable, -1 search ran out of room
static int needed(Level L, const string& k, size_t cap) {
  L.rules = without(k);
  Search s = bfs(L, cap, true);
  if (s.goal >= 0) return 0;
  return s.capped ? -1 : 1;
}

static int check(int n, char** f) {
  int bad = 0;
  for (int i = 0; i < n; i++) {
    ifstream in(f[i]);
    cout << "== " << f[i] << "\n";
    for (auto& raw : readRaw(in)) {
      Level L = build(raw);
      Search s = bfs(L, 6000000, true);
      if (s.goal < 0) { cout << raw.id << "  NO SOLUTION" << (s.capped ? " (capped)" : "") << "\n"; bad++; continue; }
      string sol = s.path(s.goal);
      Events e = replay(L, sol);
      bool ok = false;
      if (!raw.solution.empty()) replay(L, raw.solution, &ok);
      cout << left << setw(14) << raw.id << " len " << setw(4) << sol.size() << " push " << setw(3) << e.push << " in " << e.enter << "/" << e.boxenter
           << " out " << e.exit << "/" << e.boxexit << " eat " << e.eat << " inf " << e.inf << " eps " << e.eps << " heavy " << e.heavy << " states " << setw(7) << s.st.size() << " needs";
      for (auto k : NEEDS) { int r = needed(L, k, 6000000); if (r) cout << " " << k << (r < 0 ? "?" : ""); }
      if (!ok) { cout << "  STORED SOLUTION MISSING OR WRONG"; bad++; }
      cout << "\n";
    }
  }
  return bad ? 1 : 0;
}

static int stamp(const char* f) {
  ifstream in(f);
  auto raws = readRaw(in);
  in.clear(); in.seekg(0);
  map<string, string> sols;
  for (auto& r : raws) {
    Level L = build(r);
    Search s = bfs(L, 6000000, true);
    if (s.goal < 0) { cerr << r.id << ": no solution, file left alone\n"; return 1; }
    sols[r.id] = s.path(s.goal);
  }
  string line, out, cur;
  auto flush = [&] {
    if (cur.empty()) return;
    while (!out.empty() && out.back() == '\n') out.pop_back();
    out += "\nsolution " + sols[cur] + "\n\n";
  };
  while (getline(in, line)) {
    if (line.rfind("solution", 0) == 0) continue;
    if (line.rfind("level ", 0) == 0) { flush(); cur = line.substr(6); while (!cur.empty() && isspace(cur.back())) cur.pop_back(); }
    out += line + "\n";
  }
  flush();
  ofstream(f) << out;
  return 0;
}

static uint32_t digest(const Level& L, const State& s) {
  uint32_t h = 7;
  for (size_t i = 0; i < L.boxes.size(); i++) h = h * 31 + (uint32_t)((s.p[i].r + 1) * 961 + s.p[i].x * 31 + s.p[i].y);
  return h;
}

static int trace(int n, char** f) {
  Events total;
  for (int i = 0; i < n; i++) {
    ifstream in(f[i]);
    for (auto& raw : readRaw(in)) {
      Level L = build(raw);
      Search s = bfs(L, 60000, false);
      Rng g(hash<string>{}(raw.id));
      for (int k = 0; k < 25; k++) {
        string moves = s.path(pick(g, (int)s.st.size()));
        for (int j = 0; j < 40; j++) moves += DN[pick(g, 4)];
        Sim sim(L);
        cout << raw.id << " " << moves << " ";
        for (char c : moves) { sim.step((int)(strchr(DN, c) - DN)); cout << hex << digest(L, sim.s) << dec << ","; }
        cout << (sim.solved() ? " 1" : " 0") << "\n";
        total.enter += sim.ev.enter; total.exit += sim.ev.exit; total.eat += sim.ev.eat; total.inf += sim.ev.inf; total.eps += sim.ev.eps; total.heavy += sim.ev.heavy;
      }
    }
  }
  cerr << "trace covers enter " << total.enter << " exit " << total.exit << " eat " << total.eat << " inf " << total.inf << " eps " << total.eps << " heavy " << total.heavy << "\n";
  return 0;
}

// ---- making levels ------------------------------------------------------------

struct Recipe {
  string name;
  int outer = 7;
  struct R { char name; int n; string in; };
  vector<R> rooms;
  struct D { char g; char kind; char ref; string in; };
  vector<D> decls;
  int crates = 1, greens = 0, minLen = 6, maxLen = 30;
  string heavy;  // rooms that cannot be pushed while full
  string goals = "y";  // y, g, and room letters that carry goals
  string cratesIn = "O", player = "O";
  vector<string> need, ban;  // rules a solution must use, and rules it must not
  double walls = 0.18;
  bool innerGoal = false;
};

static vector<Recipe> readRecipes(const char* f) {
  vector<Recipe> out; ifstream in(f); string line;
  while (getline(in, line)) {
    if (line.empty() || line[0] == ';') continue;
    istringstream ss(line); string k; ss >> k;
    if (k == "recipe") { out.emplace_back(); ss >> out.back().name; continue; }
    Recipe& r = out.back();
    if (k == "outer") ss >> r.outer;
    else if (k == "room") { Recipe::R x; ss >> x.name >> x.n >> x.in; r.rooms.push_back(x); }
    else if (k == "twin" || k == "inf" || k == "eps") { Recipe::D d; d.kind = k[0]; ss >> d.g >> d.ref >> d.in; r.decls.push_back(d); }
    else if (k == "crates") ss >> r.crates >> r.cratesIn;
    else if (k == "greens") ss >> r.greens;
    else if (k == "heavy") ss >> r.heavy;
    else if (k == "goals") ss >> r.goals;
    else if (k == "player") ss >> r.player;
    else if (k == "need") { string x; while (ss >> x) r.need.push_back(x); }
    else if (k == "ban") { string x; while (ss >> x) r.ban.push_back(x); }
    else if (k == "len") ss >> r.minLen >> r.maxLen;
    else if (k == "walls") ss >> r.walls;
    else if (k == "innergoal") r.innerGoal = true;
  }
  return out;
}

struct Proto {
  vector<Room> rooms;
  vector<Box> boxes; vector<Pos> pos; vector<string> in;
  vector<Goal> goals;
  Level level() const {
    Level L; L.rooms = rooms; L.boxes = boxes; L.goals = goals;
    for (size_t i = 0; i < boxes.size(); i++) L.start.p[i] = pos[i];
    L.finish();
    return L;
  }
};

static bool isFrame(const Room& r, int x, int y) { return x == 0 || y == 0 || x == r.n - 1 || y == r.n - 1; }

static Pos freeCell(Proto& p, const string& in, Rng& g) {
  for (int t = 0; t < 400; t++) {
    char c = in[pick(g, (int)in.size())];
    int r = -1;
    for (size_t i = 0; i < p.rooms.size(); i++) if (p.rooms[i].name == c) r = (int)i;
    int n = p.rooms[r].n, x = pick(g, n), y = pick(g, n);
    if (p.rooms[r].w(x, y)) continue;
    Pos q{(int8_t)r, (int8_t)x, (int8_t)y};
    if (find(p.pos.begin(), p.pos.end(), q) != p.pos.end()) continue;
    return q;
  }
  return Pos{};
}

static Proto sprout(const Recipe& rc, Rng& g) {
  Proto p;
  auto add = [&](char name, int n, int doors) {
    Room r; r.name = name; r.n = n; r.wall.assign(n * n, 0);
    Level::frame(r, doors);
    for (int y = 1; y < n - 1; y++) for (int x = 1; x < n - 1; x++) if ((g() % 1000) < rc.walls * 1000) r.wall[y * n + x] = 1;
    p.rooms.push_back(r);
  };
  if (rc.outer) add('O', rc.outer, 0);
  for (auto& r : rc.rooms) add(r.name, r.n, 1 + pick(g, 15));
  for (auto& d : rc.decls) if (d.kind == 'e') add(d.g, 5, 1 + pick(g, 15));
  auto idx = [&](char c) { for (size_t i = 0; i < p.rooms.size(); i++) if (p.rooms[i].name == c) return (int)i; return -1; };
  auto put = [&](Box b, const string& in) { p.boxes.push_back(b); p.in.push_back(in); Pos q = freeCell(p, in, g); p.pos.push_back(q); };
  put({PLAYER, 'p', -1, -1}, rc.player);
  for (auto& r : rc.rooms) put({ROOM, r.name, idx(r.name), -1, rc.heavy.find(r.name) != string::npos}, r.in);
  for (auto& d : rc.decls) {
    int ref = idx(d.ref);
    if (d.kind == 't') put({TWIN, d.g, ref, -1}, d.in);
    if (d.kind == 'i') put({INF, d.g, ref, ref}, d.in);
    if (d.kind == 'e') put({EPS, d.g, idx(d.g), ref}, d.in);
  }
  for (int i = 0; i < rc.crates; i++) put({CRATE, 'y', -1, -1}, rc.cratesIn);
  for (int i = 0; i < rc.greens; i++) put({GREEN, 'g', -1, -1}, rc.cratesIn);
  return p;
}

static bool valid(const Proto& p) {
  for (size_t i = 0; i < p.pos.size(); i++) {
    if (p.pos[i].r < 0 || p.rooms[p.pos[i].r].w(p.pos[i].x, p.pos[i].y)) return false;
    for (size_t j = 0; j < i; j++) if (p.pos[i] == p.pos[j]) return false;
  }
  return true;
}

static void mutate(Proto& p, const Recipe& rc, Rng& g) {
  int times = 1 + pick(g, 3);
  while (times--) {
    int k = pick(g, 10);
    if (k < 5) {
      int r = pick(g, (int)p.rooms.size()); Room& R = p.rooms[r];
      int x = pick(g, R.n), y = pick(g, R.n);
      if (isFrame(R, x, y)) {
        if (R.name == 'O') continue;
        int m = R.n / 2;
        if (x != m && y != m) continue;
      }
      R.wall[y * R.n + x] ^= 1;
    } else if (k < 9) {
      int b = pick(g, (int)p.boxes.size());
      Pos q = freeCell(p, p.in[b], g);
      if (q.r >= 0) p.pos[b] = q;
    } else {
      int b = pick(g, (int)p.boxes.size());
      int d = pick(g, 4);
      p.pos[b].x += DX[d]; p.pos[b].y += DY[d];
      int n = p.rooms[p.pos[b].r].n;
      p.pos[b].x = clamp<int>(p.pos[b].x, 0, n - 1); p.pos[b].y = clamp<int>(p.pos[b].y, 0, n - 1);
    }
  }
}

struct Tally { uint8_t turns = 0, enter = 0, exit = 0, bin = 0, bout = 0, eat = 0, inf = 0, eps = 0, heavy = 0; int16_t last = -1; };

static double worth(const Tally& t, int depth, const Recipe& rc) {
  double s = 2.5 * min<int>(t.turns, 9) + 1.5 * min<int>(t.enter + t.exit, 6) + 3.0 * min<int>(t.bin + t.bout, 5);
  s += 8.0 * min<int>(t.eat, 2) + 10.0 * min<int>(t.inf, 1) + 10.0 * min<int>(t.eps, 1);
  s += 8.0 * min<int>(t.heavy, 2);
  s -= 0.25 * depth;  // ideas, not walking
  if (depth < rc.minLen) s -= 5.0 * (rc.minLen - depth);
  if (depth > rc.maxLen) s -= 4.0 * (depth - rc.maxLen);
  for (auto& k : rc.need) {
    int v = k == "enter" ? t.enter - t.bin : k == "boxenter" ? t.bin : k == "exit" ? t.exit - t.bout : k == "boxexit" ? t.bout : k == "eat" ? t.eat : k == "inf" ? t.inf : k == "heavy" ? t.heavy : t.eps;
    if (v <= 0) s -= 60;
  }
  for (auto& k : rc.ban) if ((k == "inf" && t.inf) || (k == "eps" && t.eps) || (k == "eat" && t.eat)) s -= 60;
  return s;
}

struct Found { double score = -1e9; Proto p; string sol; };

// Explore everything reachable, then put the goals where the most interesting line of play ends.
static Found evaluate(Proto p, const Recipe& rc, size_t cap) {
  Found best;
  p.goals.clear();
  Level L = p.level();
  struct Node { State s; int parent; uint8_t d; uint16_t depth; Tally t; };
  vector<Node> q; q.reserve(4096);
  unordered_map<Key, int, KeyHash> seen;
  unordered_map<Key, int, KeyHash> proj;
  int nb = (int)p.boxes.size();
  vector<int> goalBoxes;
  for (int i = 1; i < nb; i++) {
    char c = L.boxes[i].kind == CRATE ? 'y' : L.boxes[i].kind == GREEN ? 'g' : L.boxes[i].kind == ROOM ? L.boxes[i].name : '?';
    if (rc.goals.find(c) != string::npos) goalBoxes.push_back(i);
  }
  auto project = [&](const State& s, Key& k) {
    State t = s;
    vector<char> keep(MAXB, 0); keep[0] = 1;
    for (int b : goalBoxes) keep[b] = 1;
    for (int i = 0; i < (int)L.boxes.size(); i++) if (!keep[i]) t.p[i] = Pos{};
    k = keyOf(L, t);
  };
  q.push_back({L.start, -1, 0, 0, {}});
  seen[keyOf(L, L.start)] = 0;
  { Key k; project(L.start, k); proj[k] = 0; }
  int bestNode = -1;
  Sim sim(L);
  for (size_t h = 0; h < q.size() && q.size() < cap; h++) {
    if (q[h].depth > rc.maxLen + 6) break;
    for (int d = 0; d < 4; d++) {
      sim.s = q[h].s; sim.ev = Events{};
      if (!sim.step(d)) continue;
      if (!seen.emplace(keyOf(L, sim.s), (int)q.size()).second) continue;
      Tally t = q[h].t;
      t.enter += sim.ev.enter; t.exit += sim.ev.exit; t.bin += sim.ev.boxenter; t.bout += sim.ev.boxexit;
      t.eat += sim.ev.eat; t.inf += sim.ev.inf; t.eps += sim.ev.eps; t.heavy += sim.ev.heavy;
      if (sim.ev.push) {
        int which = -1;
        for (int i = 1; i < nb; i++) if (!(sim.s.p[i] == q[h].s.p[i])) { which = i * 4 + d; break; }
        if (which != t.last) { t.turns++; t.last = (int16_t)which; }
      }
      q.push_back({sim.s, (int)h, (uint8_t)d, (uint16_t)(q[h].depth + 1), t});
      Key k; project(sim.s, k);
      if (!proj.emplace(k, 1).second) continue;
      bool ok = true;
      bool deep = !L.rooms[sim.s.p[0].r].name || L.rooms[sim.s.p[0].r].name != 'O';
      if (L.rooms[sim.s.p[0].r].hidden) ok = false;
      for (int b : goalBoxes) {
        if (sim.s.p[b].r < 0) { if (L.boxes[b].kind == GREEN || L.boxes[b].kind == ROOM) ok = false; continue; }
        if (L.rooms[sim.s.p[b].r].hidden) ok = false;
        if (L.rooms[sim.s.p[b].r].name != 'O') deep = true;
      }
      if (rc.innerGoal && !deep) ok = false;
      if (!ok) continue;
      double w = worth(t, q.back().depth, rc);
      if (w > best.score) { best.score = w; bestNode = (int)q.size() - 1; }
    }
  }
  if (bestNode < 0) return best;
  const State& e = q[bestNode].s;
  p.goals.push_back({e.p[0], '@'});
  for (int b : goalBoxes) if (e.p[b].r >= 0) {
    char t = L.boxes[b].kind == CRATE ? '*' : L.boxes[b].kind == GREEN ? '%' : L.boxes[b].name;
    p.goals.push_back({e.p[b], t});
  }
  for (int i = bestNode; q[i].parent >= 0; i = q[i].parent) best.sol += DN[q[i].d];
  reverse(best.sol.begin(), best.sol.end());
  // clutter costs a little
  for (auto& r : p.rooms) for (int y = 1; y < r.n - 1; y++) for (int x = 1; x < r.n - 1; x++) if (r.w(x, y)) best.score -= 0.15;
  if (q.size() >= cap) best.score -= 5;  // sprawling puzzles are aimless ones
  best.p = p;
  return best;
}

static string solveLen(const Proto& p, size_t cap) {
  Level L = p.level();
  Search s = bfs(L, cap, true);
  return s.goal < 0 ? "" : s.path(s.goal);
}

static bool essential(const Proto& p, const Recipe& rc, size_t cap) {
  Level L = p.level();
  for (auto& k : rc.need) if (needed(L, k, cap) != 1) return false;
  return true;
}

// Strip everything the puzzle does not need, and wall off cells nothing ever visits.
static Proto tidy(Proto p, const Recipe& rc, size_t cap) {
  size_t len = solveLen(p, cap).size();
  for (bool again = true; again;) {
    again = false;
    for (size_t b = 1; b < p.boxes.size(); b++) {
      if (p.boxes[b].kind != CRATE && p.boxes[b].kind != GREEN) continue;
      Proto q = p;
      q.boxes.erase(q.boxes.begin() + b); q.pos.erase(q.pos.begin() + b); q.in.erase(q.in.begin() + b);
      if (solveLen(q, cap).size() == len && essential(q, rc, cap)) { p = q; again = true; break; }
    }
  }
  for (size_t r = 0; r < p.rooms.size(); r++) for (int i = 0; i < p.rooms[r].n * p.rooms[r].n; i++) {
    int n = p.rooms[r].n, x = i % n, y = i / n;
    if (!p.rooms[r].wall[i] || isFrame(p.rooms[r], x, y)) continue;
    Proto q = p; q.rooms[r].wall[i] = 0;
    if (solveLen(q, cap).size() == len && essential(q, rc, cap)) p = q;
  }
  Level L = p.level();
  Search s = bfs(L, cap, false);
  vector<vector<char>> used(p.rooms.size());
  for (size_t r = 0; r < p.rooms.size(); r++) used[r].assign(p.rooms[r].n * p.rooms[r].n, 0);
  for (auto& st : s.st) for (size_t b = 0; b < L.boxes.size(); b++) {
    Pos q = st.p[b]; if (q.r >= 0 && q.r < (int)p.rooms.size()) used[q.r][q.y * p.rooms[q.r].n + q.x] = 1;
  }
  if (!s.capped)
    for (size_t r = 0; r < p.rooms.size(); r++) for (size_t i = 0; i < used[r].size(); i++) if (!used[r][i]) {
      int n = p.rooms[r].n;
      if (isFrame(p.rooms[r], i % n, i / n)) continue;  // an unused doorway still reads as a doorway
      p.rooms[r].wall[i] = 1;
    }
  return p;
}

static string emit(const Proto& p, const string& id, const string& sol, const string& note) {
  ostringstream o;
  o << "level " << id << "\n; " << note << "\n";
  for (size_t b = 0; b < p.boxes.size(); b++) {
    auto& B = p.boxes[b];
    if (B.heavy) o << "heavy " << B.name << "\n";
    if (B.kind == TWIN) o << "twin " << B.name << " " << p.rooms[B.inner].name << "\n";
    if (B.kind == INF) o << "inf " << B.name << " " << p.rooms[B.ref].name << "\n";
    if (B.kind == EPS) o << "eps " << B.name << " " << p.rooms[B.ref].name << "\n";
  }
  string over;
  for (size_t r = 0; r < p.rooms.size(); r++) {
    int n = p.rooms[r].n;
    vector<string> g(n, string(n, '.'));
    for (int i = 0; i < n * n; i++) if (p.rooms[r].wall[i]) g[i / n][i % n] = '#';
    for (size_t b = 0; b < p.boxes.size(); b++) if (p.pos[b].r == (int)r) g[p.pos[b].y][p.pos[b].x] = p.boxes[b].name;
    for (auto& q : p.goals) if (q.p.r == (int)r) {
      char c = q.type >= 'A' && q.type <= 'F' ? (char)(q.type + 32) : q.type;
      if (g[q.p.y][q.p.x] == '.') g[q.p.y][q.p.x] = c;
      else over += string("over ") + p.rooms[r].name + " " + to_string(q.p.x) + " " + to_string(q.p.y) + " " + c + "\n";
    }
    o << "room " << p.rooms[r].name << "\n";
    for (auto& l : g) o << l << "\n";
  }
  o << over << "solution " << sol << "\n\n";
  return o.str();
}

static int make(const char* file, const string& name, int count, double seconds, unsigned seed, int lo, int hi) {
  Recipe rc; bool got = false;
  for (auto& r : readRecipes(file)) if (r.name == name) { rc = r; got = true; }
  if (!got) { cerr << "no recipe " << name << "\n"; return 1; }
  if (hi) { rc.minLen = lo; rc.maxLen = hi; }
  mutex mu;
  vector<pair<double, string>> results;
  auto t0 = chrono::steady_clock::now();
  auto spent = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
  auto work = [&](int id) {
    Rng g(seed * 977 + id);
    while (spent() < seconds) {
      Proto p; Found cur;
      for (int t = 0; t < 30; t++) { Proto q = sprout(rc, g); if (!valid(q)) continue; Found f = evaluate(q, rc, 8000); if (f.score > cur.score) cur = f; }
      double T = 8;
      Found top;
      for (int it = 0; it < 500 && spent() < seconds; it++, T *= 0.988) {
        Proto q = cur.p; mutate(q, rc, g);
        if (!valid(q)) continue;
        Found f = evaluate(q, rc, 25000);
        if (f.score > cur.score || exp((f.score - cur.score) / T) * 1000 > (g() % 1000)) {
          cur = f;
          if (f.score > top.score && solveLen(f.p, 200000).size() == f.sol.size() && essential(f.p, rc, 200000)) top = f;
        }
      }
      if (top.score < 0) continue;
      Proto done = tidy(top.p, rc, 200000);
      string sol = solveLen(done, 400000);
      if ((int)sol.size() < rc.minLen) continue;
      Level L = done.level(); Events e = replay(L, sol);
      Search all = bfs(L, 200000, false);
      ostringstream note;
      note << name << " score " << (int)top.score << " len " << sol.size() << " in " << e.enter << "/" << e.boxenter << " out " << e.exit << "/" << e.boxexit << " eat " << e.eat
           << " inf " << e.inf << " eps " << e.eps << " states " << all.st.size();
      lock_guard<mutex> lk(mu);
      results.push_back({top.score, emit(done, name + "-" + to_string(id) + "-" + to_string(results.size()), sol, note.str())});
    }
  };
  vector<thread> ts;
  for (int i = 0; i < 4; i++) ts.emplace_back(work, i);
  for (auto& t : ts) t.join();
  sort(results.begin(), results.end(), [](auto& a, auto& b) { return a.first > b.first; });
  cerr << name << ": " << results.size() << " finished\n";
  for (int i = 0; i < count && i < (int)results.size(); i++) cout << results[i].second;
  return 0;
}

int main(int c, char** v) {
  string k = c > 1 ? v[1] : "";
  if (k == "check") return check(c - 2, v + 2);
  if (k == "stamp" && c == 3) return stamp(v[2]);
  if (k == "trace") return trace(c - 2, v + 2);
  if (k == "make" && (c == 7 || c == 9)) return make(v[2], v[3], atoi(v[4]), atof(v[5]), (unsigned)atoi(v[6]), c == 9 ? atoi(v[7]) : 0, c == 9 ? atoi(v[8]) : 0);
  cerr << "usage: levelsmith check|stamp|trace FILES | make RECIPES NAME COUNT SECONDS SEED [MIN MAX]\n";
  return 2;
}
