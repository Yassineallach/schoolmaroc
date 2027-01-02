// levelsmith: checks, traces and searches for Boxwards levels.
//   levelsmith check FILE...            solve every level, print length and what it needs
//   levelsmith stamp FILE               rewrite FILE with fresh shortest solutions
//   levelsmith trace FILE...            random play dump used by tests/run_tests.gd
//   levelsmith make RECIPES NAME COUNT SECONDS SEED [MIN MAX]
//   levelsmith loosen FILE SECONDS SEED [ROOM LOST]   rewrite FILE with ROOM percent of the floor and about LOST percent of dead ends
#include <atomic>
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

// The rules worth asking about: switch one off and see whether the level still gives way.
static int eventOf(const string& k) {
  for (int e = 0; e < EVENTS; e++) if (k == EVENT_NAMES[e]) return e;
  cerr << "no rule called " << k << "\n"; exit(2);
}
// 1 needed, 0 avoidable, -1 search ran out of room
static int needed(Level L, const string& k, size_t cap) {
  L.rules.on[eventOf(k)] = false;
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
      cout << left << setw(14) << raw.id << " len " << setw(4) << sol.size() << " push " << setw(3) << e[PUSH] << " states " << setw(7) << s.st.size() << " needs";
      for (int k = ENTER; k < EVENTS; k++) {
        if (!e[k]) continue;  // this solution already does without it
        int r = needed(L, EVENT_NAMES[k], 6000000);
        if (r) cout << " " << EVENT_NAMES[k] << (r < 0 ? "?" : "");
      }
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
  h = h * 31 + s.flip; h = h * 31 + (uint32_t)(s.who[0] + 1); h = h * 31 + (uint32_t)(s.who[1] + 1);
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
        for (int e = 0; e < EVENTS; e++) total[e] += sim.ev[e];
      }
    }
  }
  cerr << "trace covers";
  for (int e = 0; e < EVENTS; e++) cerr << " " << EVENT_NAMES[e] << " " << total[e];
  cerr << "\n";
  return 0;
}

// ---- making levels ------------------------------------------------------------

struct Recipe {
  string name;
  int outer = 7;
  struct R { char name; int n; string in; int wd = 0, ht = 0; };
  vector<R> rooms;
  struct D { char g; char kind; char ref; string in; int degree; };
  vector<D> decls;
  int crates = 1, minLen = 6, maxLen = 30;
  string flip, eyes, body;  // rooms that are mirrored, can be taken over, or are the player
  int players = 1;
  int spares = 0, posts = 0;  // crates and walls with eyes
  bool wide = false;          // doorways anywhere along a side
  int doors = 0;              // with wide: this many at most to start with
  string bare;                // rooms with nothing in them and no walls round them
  int sides = 0;              // except that this many whole sides may be shut
  bool truly = false;         // without its mirrors the level must play out differently
  vector<string> rules;       // appendix rules
  string goals = "y";  // the boxes that end on a goal: y, z and room letters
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
    else if (k == "room") { Recipe::R x; string by; ss >> x.name >> by >> x.in;  // 5, or 7x3 for a long one
      sscanf(by.c_str(), "%dx%d", &x.wd, &x.ht); if (!x.ht) x.ht = x.wd; x.n = max(x.wd, x.ht); r.rooms.push_back(x); }
    else if (k == "twin" || k == "inf" || k == "eps") { Recipe::D d; d.kind = k[0]; ss >> d.g >> d.ref >> d.in; if (!(ss >> d.degree)) d.degree = 1; r.decls.push_back(d); }
    else if (k == "crates") ss >> r.crates >> r.cratesIn;
    else if (k == "flip") ss >> r.flip;
    else if (k == "eyes") ss >> r.eyes;
    else if (k == "body") ss >> r.body;
    else if (k == "players") ss >> r.players;
    else if (k == "spares") ss >> r.spares;
    else if (k == "posts") ss >> r.posts;
    else if (k == "wide") { r.wide = true; ss >> r.doors; }
    else if (k == "bare") ss >> r.bare >> r.sides;
    else if (k == "truly") r.truly = true;
    else if (k == "rule") { string x; ss >> x; r.rules.push_back(x); }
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

// An even side has no middle cell, so levels keep the two beside it shut.
static void shutMiddle(Room& r) {
  int n = r.n;
  for (int m : {n / 2 - 1, n / 2}) r.wall[m] = r.wall[(n - 1) * n + m] = r.wall[m * n] = r.wall[m * n + n - 1] = 1;
}

struct Proto {
  vector<Room> rooms;
  vector<Box> boxes; vector<Pos> pos; vector<string> in;
  vector<Goal> goals;
  uint32_t flip = 0;
  int8_t who[2] = {0, -1};
  vector<string> rules;
  int look = -1;  // the outline chosen for the main room, which then stays as it is
  Level level() const {
    Level L; L.rooms = rooms; L.boxes = boxes; L.goals = goals;
    for (size_t i = 0; i < boxes.size(); i++) L.start.p[i] = pos[i];
    L.start.flip = flip; L.start.who[0] = who[0]; L.start.who[1] = who[1];
    for (auto& k : rules) { L.enterFirst |= k == "enterfirst"; L.extrude |= k == "extrude"; L.innerPush |= k == "innerpush"; }
    L.finish();
    return L;
  }
};

static bool isFrame(const Room& r, int x, int y) { return !r.has(x, y) || r.edge(x, y); }

static bool isBare(const Recipe& rc, const Room& r) { return rc.bare.find(r.name) != string::npos; }

// A bare room is all floor. A side counts as shut when its middle is, and then all of it is.
static void layBare(Proto& p, const Recipe& rc) {
  for (auto& r : p.rooms) if (isBare(rc, r)) {
    int n = r.n, m = n / 2, left = rc.sides;
    bool shut[4] = {(bool)r.w(m, 0), (bool)r.w(n - 1, m), (bool)r.w(m, n - 1), (bool)r.w(0, m)};
    fill(r.wall.begin(), r.wall.end(), 0);
    for (int d = 0; d < 4; d++) if (shut[d] && left-- > 0)
      for (int i = 0; i < n; i++) r.wall[d == 0 ? i : d == 1 ? i * n + n - 1 : d == 2 ? (n - 1) * n + i : i * n] = 1;
  }
}

// ---- clean rooms ----------------------------------------------------------------
// A room reads at a glance when its outline is simple, nothing floats in the middle, and its halves
// match. The maker starts from such shapes and pays for every step away from them.

static void block(Room& r, int x0, int y0, int w, int h, int v) {
  for (int y = max(1, y0); y < min(r.n - 1, y0 + h); y++) for (int x = max(1, x0); x < min(r.n - 1, x0 + w); x++) if (!isFrame(r, x, y)) r.wall[y * r.n + x] = (uint8_t)v;
}

static void mirrorRoom(Room& r, bool across) {
  for (int y = 1; y < r.n - 1; y++) for (int x = 1; x < r.n - 1; x++) if (!isFrame(r, x, y)) {
    int X = across ? r.n - 1 - x : x, Y = across ? y : r.n - 1 - y;
    if (across ? X < x : Y < y) r.wall[y * r.n + x] = r.wall[Y * r.n + X];
  }
}

static void shape(Room& r, Rng& g) {
  int n = r.n, in = n - 2, k = pick(g, 100);
  block(r, 1, 1, in, in, 0);
  if (in < 1) return;
  if (in <= 3) {
    if (k < 55) return;
    if (k < 75) { bool row = g() & 1; int at = g() & 1 ? 1 : in; block(r, row ? 1 : at, row ? at : 1, row ? in : 1, row ? 1 : in, 1); }
    else if (k < 90) { int x = g() & 1 ? 1 : in, y = g() & 1 ? 1 : in; block(r, x, y, 1, 1, 1); if (g() & 1) mirrorRoom(r, g() & 1); }
    else block(r, n / 2, n / 2, 1, 1, 1);
    return;
  }
  if (k < 25) return;
  int w = max(2, in - pick(g, 3)), h = max(2, in - pick(g, 3));
  int x0 = 1 + pick(g, in - w + 1), y0 = 1 + pick(g, in - h + 1);
  if (k < 65) {  // a plain room, perhaps with an alcove or two
    block(r, 1, 1, in, in, 1); block(r, x0, y0, w, h, 0);
    int nooks = pick(g, 3);
    while (nooks--) {
      int side = pick(g, 4), at = pick(g, side & 1 ? h : w);
      if (side == 0) block(r, x0 + at, y0 - 1, 1, 1, 0);
      if (side == 2) block(r, x0 + at, y0 + h, 1, 1, 0);
      if (side == 1) block(r, x0 + w, y0 + at, 1, 1, 0);
      if (side == 3) block(r, x0 - 1, y0 + at, 1, 1, 0);
    }
  } else if (k < 88) {  // a corner taken out, or two that match
    int a = 1 + pick(g, in / 2), b = 1 + pick(g, in / 2);
    block(r, g() & 1 ? 1 : n - 1 - a, g() & 1 ? 1 : n - 1 - b, a, b, 1);
    if (g() & 1) mirrorRoom(r, g() & 1);
  } else {  // two halves with one way through
    int at = 2 + pick(g, in - 2), gap = 1 + pick(g, in); bool row = g() & 1;
    block(r, row ? 1 : at, row ? at : 1, row ? in : 1, row ? 1 : in, 1);
    block(r, row ? gap : at, row ? at : gap, 1, 1, 0);
  }
}

// The outline of the main room is chosen once for each try and never touched again. Left to itself, tidying
// turns every room into the same empty square. -1 leaves the room to the maker.
static const int LOOKS = 10;
static int outline(Room& r, Rng& g, int look) {
  int n = r.n, in = n - 2, mid = n / 2, odd = n & 1;
  if (look < 0 || r.wd != n || r.ht != n || in < 4) { shape(r, g); return -1; }
  bool doors = r.name != 'O', turn = g() & 1, far = g() & 1;
  if (doors && (look == 1 || look == 4 || look == 7 || look == 8 || look == 9)) look = 2 * pick(g, 2);  // these would shut the doorways
  int half = max(1, (in - 1) / 2), a = 1 + pick(g, doors ? max(1, half - 1) : half), b = 1 + pick(g, doors ? max(1, half - 1) : half);
  block(r, 1, 1, in, in, 0);
  auto put = [&](int x, int y, int w, int h, int v) { turn ? block(r, y, x, h, w, v) : block(r, x, y, w, h, v); };
  auto end = [&](int len) { return far ? n - 1 - len : 1; };
  if (look == 1) { int h = 2 + pick(g, in - 3); put(1, end(in - h), in, in - h, 1); }  // slim
  if (look == 2) for (int x : {1, n - 1 - a}) for (int y : {1, n - 1 - a}) block(r, x, y, a, a, 1);  // plus
  if (look == 3) { block(r, g() & 1 ? 1 : n - 1 - a, g() & 1 ? 1 : n - 1 - b, a, b, 1); }  // L
  if (look == 4) { put(1, end(b), a, b, 1); put(n - 1 - a, end(b), a, b, 1); }  // T
  if (look == 5) {  // two rooms, one way through
    int at = max(2, min(n - 3, mid - pick(g, 2)));
    int gap = g() & 1 ? mid : far ? 1 : in;
    put(at, 1, 1, in, 1); put(at, gap, 1, odd || gap != mid ? 1 : 1, 0);
  }
  if (look == 6) { int k = odd ? 1 : 2; if (odd && in >= 7 && (g() & 1)) k = 3; block(r, mid - (odd ? k / 2 : 1), mid - (odd ? k / 2 : 1), k, k, 1); }  // ring
  if (look == 7) { int w = odd ? 1 : 2, h = max(1, in / 2 + pick(g, 2) - (in < 5)); put(mid - (odd ? 0 : 1), end(h), w, h, 1); }  // U
  if (look == 8) { int w = odd ? 1 : 2, h = max(1, (in - 1) / 2 - pick(g, 2)); put(mid - (odd ? 0 : 1), 1, w, h, 1); put(mid - (odd ? 0 : 1), n - 1 - h, w, h, 1); }  // H
  if (look == 9) {  // a slim room with alcoves
    int h = max(2, in - 2); put(1, 1, in, in, 1); put(1, 2, in, h, 0);
    int c = 1 + pick(g, in);
    put(c, 1, 1, 1, 0); if (pick(g, 3)) put(n - 1 - c, far ? 1 : 2 + h, 1, 1, 0);
  }
  return look;
}

static double mess(const Room& r) {
  int n = r.n;
  auto W = [&](int x, int y) { return x < 0 || y < 0 || x >= n || y >= n || isFrame(r, x, y) || r.w(x, y); };
  int corners = 0;
  for (int y = 0; y <= n; y++) for (int x = 0; x <= n; x++) {
    int a = W(x - 1, y - 1), b = W(x, y - 1), c = W(x - 1, y), d = W(x, y), k = a + b + c + d;
    corners += k == 1 || k == 3 ? 1 : k == 2 && a == d ? 3 : 0;
  }
  vector<char> seen(n * n, 0); int loose = 0;
  for (int i = 0; i < n * n; i++) {
    if (seen[i] || !W(i % n, i / n)) continue;
    vector<int> st{i}; seen[i] = 1; bool rim = false;
    while (!st.empty()) {
      int j = st.back(); st.pop_back(); int x = j % n, y = j / n; rim |= isFrame(r, x, y);
      for (int d = 0; d < 4; d++) { int X = x + DX[d], Y = y + DY[d]; if (X >= 0 && Y >= 0 && X < n && Y < n && W(X, Y) && !seen[Y * n + X]) { seen[Y * n + X] = 1; st.push_back(Y * n + X); } }
    }
    loose += !rim;
  }
  // doorways side by side read as one opening
  int gaps = 0, open = 0;
  if (r.name != 'O') for (int d = 0; d < 4; d++) {
    bool was = false, any = false;
    for (int i = 0; i < n; i++) { int x = d & 1 ? (d == 1 ? r.ox + r.wd - 1 : r.ox) : i, y = d & 1 ? i : (d == 0 ? r.oy : r.oy + r.ht - 1); bool o = r.has(x, y) && !r.w(x, y); gaps += o && !was; any |= o; was = o; }
    open += any;
  }
  bool ns = true, we = true, d1 = true, d2 = true;
  for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) {
    bool v = r.w(x, y);
    we &= v == r.w(n - 1 - x, y); ns &= v == r.w(x, n - 1 - y); d1 &= v == r.w(y, x); d2 &= v == r.w(n - 1 - y, n - 1 - x);
  }
  return 0.9 * max(0, corners - 4) + 5.0 * loose + 1.5 * (gaps - open) - (ns || we ? 4.0 : d1 || d2 ? 2.0 : 0.0);
}

// How deliberate a handful of cells looks: in a row, side by side, or mirrored.
static double pattern(const vector<Pos>& c) {
  if (c.size() < 2) return 0;
  int x0 = 99, x1 = -1, y0 = 99, y1 = -1;
  for (auto& p : c) { x0 = min<int>(x0, p.x); x1 = max<int>(x1, p.x); y0 = min<int>(y0, p.y); y1 = max<int>(y1, p.y); }
  auto has = [&](int x, int y) { for (auto& p : c) if (p.x == x && p.y == y) return true; return false; };
  bool a = true, b = true;
  for (auto& p : c) { a &= has(x0 + x1 - p.x, p.y); b &= has(p.x, y0 + y1 - p.y); }
  bool line = x0 == x1 || y0 == y1;
  double s = line ? 2.0 : 0.0;
  if (line && x1 - x0 + y1 - y0 == (int)c.size() - 1) s += 1.0;
  if (a || b) s += c.size() > 2 || !line ? 2.0 : 0.5;
  return s;
}

static double placed(const vector<Pos>& cells, size_t rooms) {
  double s = 0;
  for (size_t r = 0; r < rooms; r++) { vector<Pos> c; for (auto& q : cells) if (q.r == (int)r) c.push_back(q); s += pattern(c); }
  return s;
}

// Marks look at home side by side, and in corners and alcoves.
static double goalCare(const vector<Room>& rooms, const vector<Pos>& at) {
  double s = 1.2 * placed(at, rooms.size());
  for (auto& q : at) {
    if (q.r >= (int)rooms.size()) continue;
    auto& r = rooms[q.r]; int k = 0;
    for (int d = 0; d < 4; d++) { int x = q.x + DX[d], y = q.y + DY[d]; k += x < 0 || y < 0 || x >= r.n || y >= r.n || r.w(x, y); }
    s += k >= 2 ? 0.8 : 0;
  }
  return s;
}

// Pieces look placed when they line up or mirror each other across the room, and piled up when they fill a corner.
static double poise(const vector<Room>& rooms, const vector<Pos>& at) {
  double s = 0;
  for (size_t r = 0; r < rooms.size(); r++) {
    vector<Pos> c; for (auto& q : at) if (q.r == (int)r) c.push_back(q);
    if (c.empty()) continue;
    auto& R = rooms[r]; int n = R.n;
    auto has = [&](int x, int y) { for (auto& p : c) if (p.x == x && p.y == y) return true; return false; };
    bool a = true, b = true, row = true, col = true; int nook = 0;
    for (auto& p : c) {
      a &= has(n - 1 - p.x, p.y); b &= has(p.x, n - 1 - p.y); row &= p.y == c[0].y; col &= p.x == c[0].x;
      bool v = !R.has(p.x, p.y - 1) || R.w(p.x, p.y - 1) || !R.has(p.x, p.y + 1) || R.w(p.x, p.y + 1);
      bool h = !R.has(p.x - 1, p.y) || R.w(p.x - 1, p.y) || !R.has(p.x + 1, p.y) || R.w(p.x + 1, p.y);
      nook += v && h;
    }
    if (n > 3) s -= 0.9 * nook;
    s += (a || b ? c.size() > 1 ? 3.0 : 0.8 : 0.0) + (c.size() > 1 && (row || col) ? 1.5 : 0.0);
  }
  return s;
}

static double roomMess(const Proto& p) {
  double s = 0;
  for (size_t r = p.look >= 0; r < p.rooms.size(); r++) s += mess(p.rooms[r]);
  return s;
}

static double untidy(const Proto& p) {
  double s = roomMess(p);
  vector<Pos> g; for (auto& q : p.goals) g.push_back(q.p);
  return s - poise(p.rooms, p.pos) - goalCare(p.rooms, g);
}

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

static Proto sprout(const Recipe& rc, Rng& g, int look) {
  Proto p;
  auto add = [&](char name, int n, int doors, int wd = 0, int ht = 0) {
    if (name == 'O' && n == 7) n += pick(g, 3);
    Room r; r.name = name; r.n = n; r.wall.assign(n * n, 0);
    Level::narrow(r, wd ? wd : n, ht ? ht : n);
    Level::frame(r, doors);
    if (rc.wide && name != 'O') {
      for (int i = 0; i < n * n; i++) if (r.edge(i % n, i / n)) r.wall[i] = rc.doors || pick(g, 100) < 55;
      if (rc.doors) for (int i = 1 + pick(g, rc.doors); i--;) { int k = 1 + pick(g, n - 2), s = pick(g, 4); r.wall[s == 0 ? k : s == 1 ? k * n + n - 1 : s == 2 ? (n - 1) * n + k : k * n] = 0; }
      if (n % 2 == 0) shutMiddle(r);
      else for (int y : {r.oy, r.oy + r.ht - 1}) for (int x : {r.ox, r.ox + r.wd - 1}) r.wall[y * n + x] = n > 1;
    }
    if (p.rooms.empty()) p.look = outline(r, g, look); else shape(r, g);
    p.rooms.push_back(r);
    layBare(p, rc);
  };
  if (rc.outer) add('O', rc.outer, 0);
  for (auto& r : rc.rooms) add(r.name, r.n, 1 + pick(g, 15), r.wd, r.ht);
  for (auto& d : rc.decls) if (d.kind == 'e') add(d.g, 5, 1 + pick(g, 15));
  auto idx = [&](char c) { for (size_t i = 0; i < p.rooms.size(); i++) if (p.rooms[i].name == c) return (int)i; return -1; };
  auto put = [&](Box b, const string& in) { p.boxes.push_back(b); p.in.push_back(in); Pos q = freeCell(p, in, g); p.pos.push_back(q); };
  int minds = 0;
  p.rules = rc.rules;
  if (rc.body.empty()) for (int i = 0; i < rc.players; i++) { put({PLAYER, 'p'}, rc.player); p.boxes.back().eyes = true; p.who[minds++] = (int8_t)i; }
  auto has = [](const string& s, char c) { return s.find(c) != string::npos; };
  for (auto& r : rc.rooms) {
    put({ROOM, r.name, idx(r.name), -1, has(rc.eyes, r.name) || has(rc.body, r.name)}, r.in);
    int i = (int)p.boxes.size() - 1;
    if (has(rc.flip, r.name)) p.flip |= 1u << i;
    if (has(rc.body, r.name)) p.who[minds++] = (int8_t)i;
  }
  for (auto& d : rc.decls) {
    int ref = idx(d.ref);
    if (d.kind == 't') put({TWIN, d.g, ref}, d.in);
    if (d.kind == 'i') put({INF, d.g, -1, ref}, d.in);
    if (d.kind == 'e') put({EPS, d.g, idx(d.g), ref}, d.in);
    p.boxes.back().degree = d.degree;
    if (has(rc.flip, d.g)) p.flip |= 1u << (p.boxes.size() - 1);
  }
  for (int i = 0; i < rc.spares; i++) { put({CRATE, 'z'}, rc.cratesIn); p.boxes.back().eyes = true; }
  for (int i = 0; i < rc.posts; i++) { put({WALL, 'w'}, "O"); p.boxes.back().eyes = true; }
  for (int i = 0; i < rc.crates; i++) put({CRATE, 'y'}, rc.cratesIn);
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
  struct Tidy { Proto& p; const Recipe& rc; ~Tidy() { layBare(p, rc); } } whenDone{p, rc};
  int times = 1 + pick(g, 3);
  while (times--) {
    int k = pick(g, 10);
    int free = p.look >= 0;
    if (k < 5 && free == (int)p.rooms.size()) k = 6 + pick(g, 4);
    if (k < 3) {
      Room& R = p.rooms[free + pick(g, (int)p.rooms.size() - free)]; int how = pick(g, 5);
      if (how == 0) shape(R, g);
      else if (how == 1) mirrorRoom(R, g() & 1);
      else block(R, 1 + pick(g, R.n - 2), 1 + pick(g, R.n - 2), 1 + pick(g, 3), 1 + pick(g, 3), pick(g, 2));
      for (size_t b = 0; b < p.pos.size(); b++) if (p.rooms[p.pos[b].r].w(p.pos[b].x, p.pos[b].y)) { Pos q = freeCell(p, p.in[b], g); if (q.r >= 0) p.pos[b] = q; }
    } else if (k < 5) {
      int r = pick(g, (int)p.rooms.size()); Room& R = p.rooms[r];
      int x = pick(g, R.n), y = pick(g, R.n);
      if (!r && free && !isFrame(R, x, y)) continue;
      if (isFrame(R, x, y)) {
        if (R.name == 'O' || !R.has(x, y)) continue;
        int m = R.n / 2;
        if (R.n % 2 == 0 ? x == m || x == m - 1 || y == m || y == m - 1 : rc.wide ? (x == R.ox || x == R.ox + R.wd - 1) && (y == R.oy || y == R.oy + R.ht - 1) : x != m && y != m) continue;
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

const int VAST = 50;  // moves from which a puzzle counts as a long one

struct Tally { uint8_t turns = 0; array<uint8_t, EVENTS> n{}; int16_t last = -1; };

static double worth(const Tally& t, int depth, const Recipe& rc) {
  // A long puzzle has to go on being about something, so its later ideas count as well.
  const int far = rc.minLen >= VAST ? 3 : 1;
  auto upTo = [&](int e, int most) { return min<int>(t.n[e], most * (far > 1 ? 2 : 1)); };
  double s = 2.5 * min<int>(t.turns, 9 * far) + 1.5 * min<int>(t.n[ENTER] + t.n[EXIT], 6 * far) + 3.0 * min<int>(t.n[BOXENTER] + t.n[BOXEXIT], 5 * far);
  s += 8.0 * upTo(EAT, 2) + 10.0 * upTo(INFOUT, 1) + 10.0 * upTo(EPSIN, 1) + 5.0 * upTo(SIDE, 3);
  s += 6.0 * upTo(CROSS, 3) + 5.0 * upTo(ASIDE, 2) + 4.0 * upTo(FLIP, 4) + 8.0 * upTo(POSSESS, 4);
  s += 12.0 * upTo(INFOUT2, 1) + 12.0 * upTo(EPSIN2, 1) + 8.0 * upTo(EXTRUDE, 3) + 5.0 * upTo(INNER, 4) + 8.0 * upTo(SWAP, 3);
  s -= 0.25 * depth;  // ideas, not walking
  if (depth < rc.minLen) s -= 5.0 * (rc.minLen - depth);
  if (depth > rc.maxLen) s -= 4.0 * (depth - rc.maxLen);
  for (auto& k : rc.need) {
    int e = eventOf(k), v = t.n[e];
    if (e == ENTER) v -= t.n[BOXENTER];
    if (e == EXIT) v -= t.n[BOXEXIT];
    if (v <= 0) s -= 60;
  }
  for (auto& k : rc.ban) if (t.n[eventOf(k)]) s -= 60;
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
  for (int i = 0; i < nb; i++) {
    char c = L.boxes[i].kind == CRATE ? L.boxes[i].name : L.boxes[i].kind == ROOM ? L.boxes[i].name : '?';
    if (rc.goals.find(c) != string::npos) goalBoxes.push_back(i);
  }
  auto project = [&](const State& s, Key& k) {
    State t = s;
    vector<char> keep(MAXB, 0);
    for (int w : s.who) if (w >= 0) keep[w] = 1;
    t.flip = 0;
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
      for (int e = 0; e < EVENTS; e++) t.n[e] = (uint8_t)min(250, t.n[e] + sim.ev[e]);
      if (sim.ev[PUSH]) {
        int which = -1;
        for (int i = 0; i < nb; i++) if (!sim.s.controlled(i) && !(sim.s.p[i] == q[h].s.p[i])) { which = i * 4 + d; break; }
        if (which != t.last) { t.turns++; t.last = (int16_t)which; }
      }
      q.push_back({sim.s, (int)h, (uint8_t)d, (uint16_t)(q[h].depth + 1), t});
      Key k; project(sim.s, k);
      if (!proj.emplace(k, 1).second) continue;
      bool ok = true;
      bool deep = false;
      for (int w : sim.s.who) if (w >= 0) {
        if (L.rooms[sim.s.p[w].r].hidden || L.boxes[w].kind == WALL) ok = false;
        if (L.rooms[sim.s.p[w].r].name != 'O') deep = true;
      }
      for (int b : goalBoxes) {
        if (sim.s.controlled(b)) continue;  // its goal is a face goal then
        if (L.rooms[sim.s.p[b].r].hidden) ok = false;
        if (L.rooms[sim.s.p[b].r].name != 'O') deep = true;
      }
      if (rc.innerGoal && !deep) ok = false;
      if (!ok) continue;
      vector<Pos> marks;
      for (int w : sim.s.who) if (w >= 0) marks.push_back(sim.s.p[w]);
      for (int b : goalBoxes) if (!sim.s.controlled(b)) marks.push_back(sim.s.p[b]);
      double w = 0.6 * worth(t, q.back().depth, rc) + 1.6 * goalCare(p.rooms, marks);
      if (w > best.score) { best.score = w; bestNode = (int)q.size() - 1; }
    }
  }
  if (bestNode < 0) return best;
  const State& e = q[bestNode].s;
  for (int w : e.who) if (w >= 0) p.goals.push_back({e.p[w], '@'});
  for (int b : goalBoxes) {
    if (e.controlled(b)) continue;
    p.goals.push_back({e.p[b], '*'});
  }
  for (int i = bestNode; q[i].parent >= 0; i = q[i].parent) best.sol += DN[q[i].d];
  reverse(best.sol.begin(), best.sol.end());
  best.score += 1.6 * poise(p.rooms, p.pos) - 1.3 * roomMess(p);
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
  if (rc.truly) {
    // One mirrored box alone is the same as a box with its contents swapped round.
    int len = (int)solveLen(p, cap).size();
    Proto q = p; q.flip = 0;
    int plain = (int)solveLen(q, cap).size();
    if (plain && abs(plain - len) < 3) return false;
  }
  return true;
}

// Strip everything the puzzle does not need, and wall off cells nothing ever visits.
static Proto tidy(Proto p, const Recipe& rc, size_t cap) {
  size_t len = solveLen(p, cap).size();
  for (bool again = true; again;) {
    again = false;
    for (size_t b = 1; b < p.boxes.size(); b++) {
      if (p.boxes[b].name != 'y') continue;  // they come last, so nothing else shifts
      Proto q = p;
      q.boxes.erase(q.boxes.begin() + b); q.pos.erase(q.pos.begin() + b); q.in.erase(q.in.begin() + b);
      if (solveLen(q, cap).size() == len && essential(q, rc, cap)) { p = q; again = true; break; }
    }
  }
  for (size_t r = p.look >= 0; r < p.rooms.size(); r++) for (int i = 0; i < p.rooms[r].n * p.rooms[r].n; i++) {
    int n = p.rooms[r].n, x = i % n, y = i / n;
    if (!p.rooms[r].wall[i] || isFrame(p.rooms[r], x, y) || isBare(rc, p.rooms[r])) continue;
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
    for (size_t r = p.look >= 0; r < p.rooms.size(); r++) for (size_t i = 0; i < used[r].size(); i++) if (!used[r][i]) {
      int n = p.rooms[r].n;
      if (isFrame(p.rooms[r], i % n, i / n) || isBare(rc, p.rooms[r])) continue;  // an unused doorway still reads as a doorway
      p.rooms[r].wall[i] = 1;
    }
  return p;
}

// A piece that is never pushed, entered or left in the solution is only there to mislead.
static bool idle(const Proto& p, const string& sol) {
  Level L = p.level(); Sim sim(L);
  size_t nb = p.boxes.size();
  vector<char> used(nb, 0);
  for (size_t b = 0; b < nb; b++) if (p.boxes[b].kind == INF || p.boxes[b].kind == EPS) used[b] = 1;  // they catch, and need not move
  for (char c : sol) {
    State was = sim.s; sim.step((int)(strchr(DN, c) - DN));
    for (size_t b = 0; b < nb; b++) {
      if (!(was.p[b] == sim.s.p[b]) || sim.s.controlled((int)b)) used[b] = 1;
      if (was.p[b].r != sim.s.p[b].r) for (size_t k = 0; k < nb; k++) if (p.boxes[k].inner >= 0 && (p.boxes[k].inner == was.p[b].r || p.boxes[k].inner == sim.s.p[b].r)) used[k] = 1;
    }
  }
  return find(used.begin(), used.end(), 0) != used.end();
}

// Straighten walls and line things up for as long as the same idea stays unavoidable.
static Proto polish(Proto p, const Recipe& rc, size_t cap, Rng& g, double seconds) {
  auto t0 = chrono::steady_clock::now();
  Search s0 = bfs(p.level(), cap, true);
  if (s0.goal < 0) return p;
  int len0 = (int)s0.path(s0.goal).size();
  int lo = max(3, len0 * 2 / 3), hi = max(rc.maxLen, len0) + 2;
  double cost = untidy(p) + 0.5 * log2((double)s0.st.size());
  for (int stale = 0; stale < 260 && chrono::duration<double>(chrono::steady_clock::now() - t0).count() < seconds; stale++) {
    Proto q = p;
    int k = pick(g, 12), free = q.look >= 0;
    if (free == (int)q.rooms.size()) k = 5 + pick(g, 7);
    if (k < 5) {
      Room& R = q.rooms[free + pick(g, (int)q.rooms.size() - free)];
      if (k == 0) mirrorRoom(R, g() & 1);
      else if (k == 1) { int v = pick(g, 2); bool row = g() & 1; int at = 1 + pick(g, R.n - 2); block(R, row ? 1 : at, row ? at : 1, row ? R.n : 1, row ? 1 : R.n, v); }
      else block(R, 1 + pick(g, R.n - 2), 1 + pick(g, R.n - 2), 1 + pick(g, 3), 1 + pick(g, 3), pick(g, 3) == 0);
    } else if (k < 9) {
      int b = pick(g, (int)q.pos.size()), d = pick(g, 4), far = 1 + pick(g, 2);
      q.pos[b].x += (int8_t)(DX[d] * far); q.pos[b].y += (int8_t)(DY[d] * far);
      int n = q.rooms[q.pos[b].r].n;
      if (q.pos[b].x < 0 || q.pos[b].y < 0 || q.pos[b].x >= n || q.pos[b].y >= n) continue;
    } else {
      auto& a = q.goals[pick(g, (int)q.goals.size())].p; int d = pick(g, 4), far = 1 + pick(g, 2);
      a.x += (int8_t)(DX[d] * far); a.y += (int8_t)(DY[d] * far);
    }
    layBare(q, rc);
    if (!valid(q)) continue;
    bool fine = true;
    for (size_t i = 0; i < q.goals.size() && fine; i++) {
      Pos a = q.goals[i].p; auto& R = q.rooms[a.r];
      fine = a.x >= 0 && a.y >= 0 && a.x < R.n && a.y < R.n && !R.w(a.x, a.y);
      for (size_t j = 0; j < i; j++) fine &= !(q.goals[j].p == a);
    }
    if (!fine || untidy(q) > cost) continue;
    Search s = bfs(q.level(), cap, true);
    if (s.goal < 0) continue;
    string sol = s.path(s.goal);
    double c = untidy(q) + 0.5 * log2((double)s.st.size());
    if (c >= cost - 1e-9 || (int)sol.size() < lo || (int)sol.size() > hi || idle(q, sol) || !essential(q, rc, cap)) continue;
    p = q; cost = c; stale = 0;
  }
  return p;
}

static string emit(const Proto& p, const string& id, const string& sol, const string& note) {
  ostringstream o;
  o << "level " << id << "\n; " << note << "\n";
  for (auto& k : p.rules) o << "rule " << k << "\n";
  for (size_t b = 0; b < p.boxes.size(); b++) {
    auto& B = p.boxes[b];
    bool mine = p.who[0] == (int)b || p.who[1] == (int)b;
    if (B.kind == ROOM && mine) o << "player " << B.name << "\n";
    if (B.kind == ROOM && B.eyes && !mine) o << "eyes " << B.name << "\n";
    if (p.flip >> b & 1) o << "flip " << B.name << "\n";
    string deg = B.degree > 1 ? " " + to_string(B.degree) : "";
    if (B.kind == TWIN) o << "twin " << B.name << " " << p.rooms[B.inner].name << "\n";
    if (B.kind == INF) o << "inf " << B.name << " " << p.rooms[B.ref].name << deg << "\n";
    if (B.kind == EPS) o << "eps " << B.name << " " << p.rooms[B.ref].name << deg << "\n";
  }
  string over;
  for (size_t r = 0; r < p.rooms.size(); r++) {
    int n = p.rooms[r].n;
    vector<string> g(n, string(n, '.'));
    for (int i = 0; i < n * n; i++) if (p.rooms[r].wall[i]) g[i / n][i % n] = p.rooms[r].has(i % n, i / n) ? '#' : '=';
    for (size_t b = 0; b < p.boxes.size(); b++) if (p.pos[b].r == (int)r) g[p.pos[b].y][p.pos[b].x] = p.boxes[b].name;
    for (auto& q : p.goals) if (q.p.r == (int)r) {
      if (g[q.p.y][q.p.x] == '.') g[q.p.y][q.p.x] = q.type;
      else over += string("over ") + p.rooms[r].name + " " + to_string(q.p.x) + " " + to_string(q.p.y) + " " + q.type + "\n";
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
  // Long solutions need room to look around in.
  const bool vast = lo >= VAST;
  const size_t seek = vast ? 60000 : 15000, prove = vast ? 400000 : 100000;
  mutex mu;
  vector<pair<double, string>> results;
  auto t0 = chrono::steady_clock::now();
  auto spent = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
  auto keep = [&](const Proto& done, const string& sol, double score, const string& kin, int id) {
    Level L = done.level(); Events e = replay(L, sol);
    Search all = bfs(L, vast ? 400000 : 200000, false);
    ostringstream note;
    note << name << " score " << (int)score << " len " << sol.size() << " states " << all.st.size() << " kin " << kin << " mess " << (int)round(untidy(done)) << " look " << done.look;
    for (int k = ENTER; k < EVENTS; k++) if (e[k]) note << " " << EVENT_NAMES[k] << " " << e[k];
    // Two players move in the order the file lists them, which can differ from the order used here.
    istringstream back(emit(done, name, sol, ""));
    Search again = bfs(build(readRaw(back).at(0)), 400000, true);
    bool solves = false;
    istringstream twice(emit(done, name, sol, ""));
    replay(build(readRaw(twice).at(0)), sol, &solves);
    if (!solves || again.goal < 0 || again.path(again.goal).size() != sol.size()) return;
    lock_guard<mutex> lk(mu);
    results.push_back({score, emit(done, name + "-" + to_string(id) + "-" + to_string(results.size()), sol, note.str())});
  };
  auto work = [&](int id) {
    Rng g(seed * 977 + id);
    for (int round = 0; spent() < seconds; round++) {
      Found cur; int look = (id * 3 + round + (int)seed) % LOOKS;
      for (int t = 0; t < 30; t++) { Proto q = sprout(rc, g, look); if (!valid(q)) continue; Found f = evaluate(q, rc, vast ? 20000 : 5000); if (f.score > cur.score) cur = f; }
      double T = 8;
      Found top;
      for (int it = 0; it < 260 && spent() < seconds * 1.3; it++, T *= 0.975) {
        Proto q = cur.p; mutate(q, rc, g);
        if (!valid(q)) continue;
        Found f = evaluate(q, rc, seek);
        if (f.score > cur.score || exp((f.score - cur.score) / T) * 1000 > (g() % 1000)) {
          cur = f;
          if (f.score > top.score && solveLen(f.p, prove).size() == f.sol.size() && !idle(f.p, f.sol) && essential(f.p, rc, prove)) top = f;
        }
      }
      if (top.score < -1e8) continue;
      Proto done = polish(tidy(top.p, rc, prove), rc, prove, g, 2.5);
      string sol = solveLen(done, 400000);
      if ((int)sol.size() < rc.minLen || idle(done, sol)) continue;
      string kin = to_string(seed) + "." + to_string(id) + "." + to_string(round);
      if (vast) {  // stretch it for as long as that works, and keep only the last
        double score = top.score;
        for (int tries = 0; tries < 160 && (int)sol.size() < rc.maxLen && spent() < seconds * 1.4; tries++) {
          Proto q = done; mutate(q, rc, g);
          if (!valid(q)) continue;
          Recipe more = rc; more.minLen = (int)sol.size() + 4;
          Found f = evaluate(q, more, seek);
          if (f.score < score - 6 || (int)f.sol.size() < more.minLen || idle(f.p, f.sol)) continue;
          Proto neat = tidy(f.p, rc, prove);
          string s = solveLen(neat, prove);
          if ((int)s.size() < more.minLen || idle(neat, s) || !essential(neat, rc, prove)) continue;
          done = neat; sol = s; score = f.score; tries = 0;
        }
        keep(done, sol, score, kin, id);
        continue;
      }
      keep(done, sol, top.score, kin, id);
      // The same rooms again with one thing moved, to ask for more.
      Recipe more = rc; more.minLen = (int)sol.size() + 5; more.maxLen = (int)sol.size() + 20;
      Found twist;
      for (int it = 0; it < 45; it++) {
        Proto q = done; int b = pick(g, (int)q.pos.size()); Pos c = freeCell(q, q.in[b], g);
        if (it && c.r >= 0) q.pos[b] = c;
        Found f = evaluate(q, more, seek);
        if (f.score > twist.score && (int)f.sol.size() >= more.minLen && !idle(f.p, f.sol) && solveLen(f.p, prove).size() == f.sol.size() && essential(f.p, rc, prove)) twist = f;
      }
      if (twist.score > -1e8) keep(twist.p, twist.sol, twist.score, kin, id);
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

// ---- loosening levels that exist ------------------------------------------------
// The same puzzle with more room in it and fewer moves that cannot be made good. What it cannot do without, the rules its
// solution meets and the work in it stay as they were.

struct Feel {
  string sol;
  int states = 0, traps = 0, pushes = 0, turns = 0, floor = 0, big = 0;  // traps: steps of the solution beside which a wrong one loses
  double lost = 100;  // percent of the positions there are; of those no deeper than the solution when there are too many to see them all
  int strolls = 0;  // steps straight on with nothing to push, from the third on
  Events ev;
  bool capped = false;
};

static int floorOf(const Room& r) { return (int)count(r.wall.begin(), r.wall.end(), 0); }

static Feel feelOf(const Level& L, size_t rooms, size_t cap) {
  Feel f;
  Sim sim(L);
  unordered_map<Key, int, KeyHash> id;
  vector<State> st{L.start}; vector<pair<int, int>> links; vector<int> parent{-1}; vector<uint8_t> dir{0}; vector<char> good, unseen; vector<int> depth{0};
  id[keyOf(L, L.start)] = 0;
  int goal = -1;
  for (size_t h = 0; h < st.size(); h++) {
    sim.s = st[h]; good.push_back(sim.solved()); unseen.push_back(0);
    if (good.back()) { if (goal < 0) goal = (int)h; continue; }  // the level ends here
    for (int d = 0; d < 4; d++) {
      sim.s = st[h];
      if (!sim.step(d)) continue;
      auto [it, fresh] = id.emplace(keyOf(L, sim.s), (int)st.size());
      if (fresh) {
        if (st.size() >= cap) { f.capped = true; unseen[h] = 1; id.erase(it); continue; }
        st.push_back(sim.s); parent.push_back((int)h); dir.push_back((uint8_t)d); depth.push_back(depth[h] + 1);
      }
      links.push_back({(int)h, it->second});
    }
  }
  if (goal < 0) return f;
  for (int i = goal; parent[i] >= 0; i = parent[i]) f.sol += DN[dir[i]];
  reverse(f.sol.begin(), f.sol.end());
  int n = (int)st.size();
  vector<int> head(n + 1), from(links.size());
  for (auto& l : links) head[l.second + 1]++;
  for (int i = 0; i < n; i++) head[i + 1] += head[i];
  auto at = head; for (auto& l : links) from[at[l.second]++] = l.first;
  auto spread = [&](vector<char>& m) {  // to everything from which one of these can be reached
    vector<int> q; for (int i = 0; i < n; i++) if (m[i]) q.push_back(i);
    for (size_t i = 0; i < q.size(); i++) for (int k = head[q[i]]; k < head[q[i] + 1]; k++) if (!m[from[k]]) { m[from[k]] = 1; q.push_back(from[k]); }
  };
  spread(good); spread(unseen);
  int won = 0, dead = 0;
  for (int i = 0; i < n; i++) if (!f.capped || depth[i] <= (int)f.sol.size()) { won += good[i]; dead += !good[i] && !unseen[i]; }
  f.states = n; f.lost = 100.0 * dead / (won + dead);
  int last = -1, run = 0; char way = 0;
  sim.s = L.start; sim.ev = Events{};
  for (char c : f.sol) {
    State was = sim.s; Events ev = sim.ev; bool trap = false;
    for (int d = 0; d < 4; d++) {
      sim.s = was;
      if (DN[d] == c || !sim.step(d)) continue;
      auto it = id.find(keyOf(L, sim.s));
      trap |= it != id.end() && !good[it->second] && !unseen[it->second];
    }
    f.traps += trap;
    sim.s = was; sim.ev = ev; sim.step((int)(strchr(DN, c) - DN));
    bool push = false;
    for (int b = 0; b < (int)L.boxes.size(); b++) if (!was.controlled(b) && !(was.p[b] == sim.s.p[b])) { f.pushes++; f.turns += last >= 0 && last != b; last = b; push = true; break; }
    run = push ? 0 : c == way ? run + 1 : 1; way = c;
    f.strolls += run > 2;
  }
  f.ev = sim.ev;
  for (size_t r = 0; r < rooms; r++) if (floorOf(L.rooms[r]) > f.floor) { f.floor = floorOf(L.rooms[r]); f.big = (int)r; }
  return f;
}

static Proto protoOf(const RawLevel& raw) {
  Level L = build(raw); Proto p;
  p.rooms.assign(L.rooms.begin(), L.rooms.begin() + raw.rooms.size());
  for (size_t b = 0; b < L.boxes.size(); b++) if (L.start.p[b].r >= 0) {  // the others are made when a paradox needs them
    p.boxes.push_back(L.boxes[b]); p.pos.push_back(L.start.p[b]); p.in.push_back(string(1, p.rooms[L.start.p[b].r].name));
  }
  p.goals = L.goals; p.flip = L.start.flip; p.rules = raw.rules;
  p.who[0] = L.start.who[0]; p.who[1] = L.start.who[1];
  return p;
}

// One more row and column. A room that is a box gets two of each, so that the doorways stay in the middle.
static bool widen(Proto& p, int r, Rng& g, int most) {
  Room& R = p.rooms[r];
  bool boxed = false; for (auto& b : p.boxes) boxed |= b.inner == r;
  if (R.wd != R.n || R.ht != R.n || R.n + 1 + boxed > most || R.n < 5 || (boxed && R.n % 2 == 0)) return false;
  vector<int> rows, cols;
  int i = 1 + pick(g, boxed ? R.n / 2 - 1 : R.n - 2), j = 1 + pick(g, boxed ? R.n / 2 - 1 : R.n - 2);
  for (int k = 0; k < R.n; k++) {
    rows.push_back(k); cols.push_back(k);
    if (k == i || (boxed && k == R.n - 1 - i)) rows.push_back(k);
    if (k == j || (boxed && k == R.n - 1 - j)) cols.push_back(k);
  }
  int n = (int)rows.size();
  Room N = R; N.n = N.wd = N.ht = n; N.wall.assign(n * n, 0);
  for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) N.wall[y * n + x] = R.wall[rows[y] * R.n + cols[x]];
  if (boxed) for (int k : {i, R.n - 1 - i}) if (!R.w(0, k) || !R.w(R.n - 1, k)) return false;
  if (boxed) for (int k : {j, R.n - 1 - j}) if (!R.w(k, 0) || !R.w(k, R.n - 1)) return false;
  auto shift = [&](Pos& q) {
    if (q.r != r) return;
    q.x = (int8_t)(std::find(cols.begin(), cols.end(), q.x) - cols.begin()); q.y = (int8_t)(std::find(rows.begin(), rows.end(), q.y) - rows.begin());
  };
  for (auto& q : p.pos) shift(q);
  for (auto& q : p.goals) shift(q.p);
  R = N;
  return true;
}

// Floor behind walls that nothing stands in and nothing can get into.
static int shutOff(const Proto& p) {
  int out = 0;
  for (size_t r = 0; r < p.rooms.size(); r++) {
    const Room& R = p.rooms[r]; int n = R.n; vector<uint8_t> seen(n * n), live(n * n);
    for (auto& q : p.pos) if (q.r == (int)r) live[q.y * n + q.x] = 1;
    for (auto& q : p.goals) if (q.p.r == (int)r) live[q.p.y * n + q.p.x] = 1;
    for (int i = 0; i < n * n; i++) {
      if (seen[i] || R.wall[i]) continue;
      vector<int> part{i}; seen[i] = 1; bool used = false;
      for (size_t k = 0; k < part.size(); k++) {
        int x = part[k] % n, y = part[k] / n; used |= live[part[k]] || R.edge(x, y);
        for (int d = 0; d < 4; d++) { int u = x + DX[d], v = y + DY[d]; if (R.has(u, v) && !R.w(u, v) && !seen[v * n + u]) { seen[v * n + u] = 1; part.push_back(v * n + u); } }
      }
      if (!used) out += (int)part.size();
    }
  }
  return out;
}

static bool plainRoom(const Room& r) {
  int x0 = 99, y0 = 99, x1 = -1, y1 = -1, k = 0;
  for (int y = 0; y < r.n; y++) for (int x = 0; x < r.n; x++) if (!isFrame(r, x, y) && !r.w(x, y)) { k++; x0 = min(x0, x); y0 = min(y0, y); x1 = max(x1, x); y1 = max(y1, y); }
  return k == (x1 - x0 + 1) * (y1 - y0 + 1);
}

static string body(const Proto& p) { string s = emit(p, "x", "", ""); return s.substr(s.find("\n; \n") + 4, s.rfind("solution") - s.find("\n; \n") - 4); }

static pair<string, string> loosen(const RawLevel& raw, double seconds, unsigned seed, int roomy, int mild, string& says) {
  Rng g(seed * 7919u + (unsigned)hash<string>{}(raw.id));
  auto t0 = chrono::steady_clock::now();
  auto spent = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count() / seconds; };
  const Proto first = protoOf(raw);
  const size_t rooms = first.rooms.size();
  const Feel was = feelOf(first.level(), rooms, 250000);
  const size_t cap = was.capped ? 60000 : clamp<size_t>(was.states * 3, 30000, 300000);
  const Feel is = was.capped ? feelOf(first.level(), rooms, cap) : was;
  if (is.sol.empty()) { says = "left alone"; return {}; }
  const int len = (int)is.sol.size(), target = clamp(is.floor * roomy / 100, is.floor + 3, 38), work = len - is.strolls;
  vector<string> needs; vector<bool> unsure;
  for (int e = ENTER; e < EVENTS; e++) if (is.ev[e]) { int k = needed(first.level(), EVENT_NAMES[e], cap * 2); if (k) { needs.push_back(EVENT_NAMES[e]); unsure.push_back(k < 0); } }
  auto unturned = [&](Proto p) { p.flip = 0; return (int)solveLen(p, cap).size(); };
  bool mirrors = false; if (first.flip) { int k = unturned(first); mirrors = !k || abs(k - len) >= 3; }
  const bool slack = idle(first, is.sol), plain = plainRoom(first.rooms[is.big]);
  string bare; for (auto& r : first.rooms) if (r.n > 1 && r.n < 7 && floorOf(r) == r.n * r.n) bare += r.name;  // boxes without walls stay so
  auto solid = [](const Room& r) { int k = 0; for (int y = 0; y < r.n; y++) for (int x = 0; x < r.n; x++) k += !isFrame(r, x, y) && r.w(x, y); return k; };
  auto inDoors = [&](const Proto& p) { int k = 0; for (auto& q : p.pos) { auto& R = p.rooms[q.r]; k += R.n > 1 && bare.find(R.name) == string::npos && R.edge(q.x, q.y); } return k; };
  const int blocks = solid(first.rooms[is.big]);
  const int doored = inDoors(first), shut = shutOff(first);
  const double messy = mess(first.rooms[is.big]);
  auto price = [&](const Proto& p, const Feel& f) {
    int n = (int)f.sol.size();
    double c = 0.6 * max(0.0, f.lost - mild) + 0.02 * f.lost + 90.0 * f.traps / n + 1.3 * max(0, target - f.floor) + 1.0 * max(0, f.floor - target - 3);
    c += 1.6 * max(0, f.strolls - is.strolls) + 2.0 * max(0, work - (n - f.strolls));  // a longer walk is not a longer puzzle
    c += 3.0 * max(0, inDoors(p) - doored);
    c += 0.35 * max(0, solid(p.rooms[f.big]) - blocks);
    c += 1.2 * max(0, len - n) + 1.0 * max(0, n - len - 2) + 3.0 * max(0.0, log2(f.states / max(12000.0, 2.0 * is.states)));
    c += 40 * max(0.0, 0.9 * is.pushes / len - 1.0 * f.pushes / n) + (plain || !plainRoom(p.rooms[f.big]) ? 0 : 7);
    vector<Pos> marks; for (auto& q : p.goals) marks.push_back(q.p);
    double tidy = max(mess(p.rooms[is.big]), messy);
    for (size_t r = 0; r < rooms; r++) if ((int)r != is.big) tidy += mess(p.rooms[r]);
    return c + 0.8 * (tidy - poise(p.rooms, p.pos) - goalCare(p.rooms, marks));
  };
  Proto cur = first, best = first; Feel bestFeel = is;
  double now = price(first, is), least = now;
  int tried = 0;
  for (double at; (at = spent()) < 1;) {
    double T = 16.0 * pow(0.02, at);  // wander first, then settle
    if (tried++ % 400 == 399 && at > 0.5) { cur = best; now = least; }
    Proto p = cur; bool moved = false;
    for (int times = 1 + pick(g, 3); times--;) {
      int k = pick(g, 20); Room& M = p.rooms[pick(g, 4) ? is.big : pick(g, (int)rooms)];
      if (k < 3) { int w = pick(g, 2) ? is.big : pick(g, (int)rooms); moved |= widen(p, w, g, first.rooms[w].name == 'O' ? 10 : w == is.big ? 9 : 7); }
      else if (k < 9) {
        if (M.n < 3 || bare.find(M.name) != string::npos) continue;
        int x = 1 + pick(g, M.n - 2), y = 1 + pick(g, M.n - 2), w = 1 + pick(g, 3), h = 1 + pick(g, 3), v = pick(g, 4) == 0;
        block(M, x, y, w, h, v);
        if (pick(g, 3) == 0) { bool a = g() & 1; block(M, a ? M.n - x - w : x, a ? y : M.n - y - h, w, h, v); }
        moved = true;
      } else if (k < 15) {
        auto& q = p.pos[pick(g, (int)p.pos.size())]; int d = pick(g, 4), far = 1 + pick(g, 2), n = p.rooms[q.r].n;
        q.x += (int8_t)(DX[d] * far); q.y += (int8_t)(DY[d] * far); moved = true;
        if (q.x < 0 || q.y < 0 || q.x >= n || q.y >= n) { moved = false; break; }
      } else {
        auto& q = p.goals[pick(g, (int)p.goals.size())].p; int n = p.rooms[q.r].n;
        if (k < 19) { int d = pick(g, 4), far = 1 + pick(g, 2); q.x += (int8_t)(DX[d] * far); q.y += (int8_t)(DY[d] * far); }
        else { q.x = (int8_t)pick(g, n); q.y = (int8_t)pick(g, n); }
        moved = true;
        if (q.x < 0 || q.y < 0 || q.x >= n || q.y >= n) { moved = false; break; }
      }
    }
    if (!moved || !valid(p)) continue;
    bool fine = true;
    for (size_t i = 0; i < p.goals.size() && fine; i++) {
      Pos q = p.goals[i].p; fine = !p.rooms[q.r].w(q.x, q.y);
      for (size_t j = 0; j < i; j++) fine &= !(p.goals[j].p == q);
    }
    if (!fine || shutOff(p) > shut) continue;
    Level L = p.level();
    Search quick = bfs(L, cap, true);
    if (quick.goal < 0) continue;
    int n = quick.depth[quick.goal];
    if (n * 20 < len * 17 || n > len * 4 / 3 + 3) continue;
    Feel f = feelOf(L, rooms, cap);
    if (f.sol.empty() || (f.capped && !was.capped) || (n - f.strolls) * 20 < work * 18 || f.turns + 1 < is.turns) continue;
    for (int e = ENTER; e < EVENTS; e++) if (f.ev[e] && !is.ev[e] && e != ENTER && e != EXIT) fine = false;
    if (!fine) continue;
    double c = price(p, f);
    if (c > now && exp((now - c) / T) * 1000 < (g() % 1000)) continue;
    if (!slack && idle(p, f.sol)) continue;
    for (size_t i = 0; i < needs.size() && fine; i++) { int k = needed(L, needs[i], cap * 2); fine = k == 1 || (k < 0 && unsure[i]); }
    if (fine && mirrors) { int k = unturned(p); fine = !k || abs(k - (int)f.sol.size()) >= 3; }
    if (!fine) continue;
    cur = p; now = c;
    if (c < least - 1e-9) { best = p; least = c; bestFeel = f; }
  }
  // Read it back as the game will, since the file lists two players in its own order.
  istringstream back("level x\n" + body(best) + "solution u\n");
  Feel f = feelOf(build(readRaw(back).at(0)), rooms, cap);
  ostringstream o;
  o << fixed << setprecision(0) << "len " << len << " to " << f.sol.size() << ", lost " << is.lost << "% to " << f.lost << "%, traps " << is.traps << " to " << f.traps
    << ", strolling " << is.strolls << " to " << f.strolls << ", floor " << is.floor << " to " << f.floor << ", positions " << is.states << " to " << f.states << ", tried " << tried;
  says = o.str();
  if (f.sol.size() != bestFeel.sol.size() || body(best) == body(first)) { says += ", kept as it was"; return {}; }
  return {body(best), f.sol};
}

// Rewrites FILE. Everything about a level but its rooms and its solution stays.
static int loosenAll(const char* file, double seconds, unsigned seed, int roomy, int mild) {
  ifstream in(file);
  stringstream all; all << in.rdbuf();
  auto raws = readRaw(all);
  vector<pair<string, string>> out(raws.size());
  atomic<size_t> next{0}; mutex mu;
  vector<thread> ts;
  for (int t = 0; t < 4; t++) ts.emplace_back([&] {
    for (size_t i; (i = next++) < raws.size();) {
      string says; out[i] = loosen(raws[i], seconds, seed, roomy, mild, says);
      lock_guard<mutex> lk(mu); cout << raws[i].id << ": " << says << endl;
    }
  });
  for (auto& t : ts) t.join();
  istringstream text(all.str());
  string line, res; int at = -1;
  while (getline(text, line)) {
    string word = line.substr(0, line.find(' '));
    if (word == "level") at++;
    if (at < 0 || out[at].first.empty()) { res += line + "\n"; continue; }
    if (word == "level" || word == "side" || word == "style" || word == "title" || line.empty() || line[0] == ';') res += line + "\n";
    if (word == "solution") res += out[at].first + "solution " + out[at].second + "\n";
  }
  ofstream(file) << res;
  return 0;
}

int main(int c, char** v) {
  string k = c > 1 ? v[1] : "";
  if (k == "check") return check(c - 2, v + 2);
  if (k == "stamp" && c == 3) return stamp(v[2]);
  if (k == "trace") return trace(c - 2, v + 2);
  if (k == "make" && (c == 7 || c == 9)) return make(v[2], v[3], atoi(v[4]), atof(v[5]), (unsigned)atoi(v[6]), c == 9 ? atoi(v[7]) : 0, c == 9 ? atoi(v[8]) : 0);
  if (k == "loosen" && (c == 5 || c == 7)) return loosenAll(v[2], atof(v[3]), (unsigned)atoi(v[4]), c == 7 ? atoi(v[5]) : 130, c == 7 ? atoi(v[6]) : 58);
  cerr << "usage: levelsmith check|stamp|trace FILES | make RECIPES NAME COUNT SECONDS SEED [MIN MAX] | loosen FILE SECONDS SEED [ROOM LOST]\n";
  return 2;
}
