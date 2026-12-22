// Tuckbox rules, C++ side. Must stay in step with src/core/puzzle.gd;
// tests/run_tests.gd replays traces from `levelsmith trace` to prove it.
#pragma once
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstring>
#include <fstream>
#include <iostream>
#include <map>
#include <sstream>
#include <string>
#include <unordered_map>
#include <vector>

enum Kind : uint8_t { PLAYER, CRATE, GREEN, ROOM, TWIN, INF, EPS };
constexpr int MAXB = 18, MAXR = 22;
constexpr int DX[4] = {0, 1, 0, -1}, DY[4] = {-1, 0, 1, 0};
constexpr char DN[5] = "urdl";

struct Pos {
  int8_t r = -1, x = 0, y = 0;
  bool operator==(const Pos& o) const { return r == o.r && x == o.x && y == o.y; }
};

struct Room {
  char name = '?';
  int n = 0;
  std::vector<uint8_t> wall;
  bool hidden = false;  // built on demand by a paradox
  bool w(int x, int y) const { return wall[y * n + x]; }
};

struct Goal {
  Pos p;
  char type;  // '@' player, '*' crate, '%' green, 'A'.. that box
};

struct Box {
  Kind kind;
  char name;
  int inner = -1;  // room you land in when entering
  int ref = -1;    // room whose paradox this resolves (INF, EPS)
  bool heavy = false;  // cannot be pushed while something is inside
};

struct State {
  std::array<Pos, MAXB> p;
};

struct Events {
  int push = 0, enter = 0, exit = 0, eat = 0, inf = 0, eps = 0, boxenter = 0, boxexit = 0, heavy = 0;
};

struct Rules {
  bool playerEnter = true, boxEnter = true, playerExit = true, boxExit = true, eat = true, inf = true, eps = true, heavy = true;
};

struct Level {
  std::string id;
  std::vector<Room> rooms;
  std::vector<Box> boxes;
  std::vector<Goal> goals;
  std::vector<int> boxOf;           // room -> its real box, or -1
  std::vector<int> infOf, epsOf;    // room -> paradox box index, or -1
  std::vector<Pos> infSpawn, epsSpawn;
  State start;
  std::string solution;
  Rules rules;

  int addRoom(char name, int n) {
    Room r;
    r.name = name; r.n = n; r.wall.assign(n * n, 0);
    rooms.push_back(r);
    return (int)rooms.size() - 1;
  }
  int find(char name) const {
    for (size_t i = 0; i < rooms.size(); i++) if (rooms[i].name == name) return (int)i;
    return -1;
  }

  // Index lookups, plus hidden paradox boxes for rooms that have none in the level.
  void finish() {
    size_t nr = rooms.size();
    boxOf.assign(nr, -1); infOf.assign(nr, -1); epsOf.assign(nr, -1);
    infSpawn.assign(nr, Pos{}); epsSpawn.assign(nr, Pos{});
    for (size_t i = 0; i < boxes.size(); i++) {
      auto& b = boxes[i];
      if (b.kind == ROOM || b.kind == EPS) boxOf[b.inner] = (int)i;
      if (b.kind == INF) infOf[b.ref] = (int)i;
      if (b.kind == EPS) epsOf[b.ref] = (int)i;
    }
    std::vector<int> roomBoxes;
    bool twins = false;
    for (auto& b : boxes) { if (b.kind == ROOM) roomBoxes.push_back(b.inner); if (b.kind == TWIN) twins = true; }
    for (int r : roomBoxes) {
      if (infOf[r] < 0 && boxes.size() < MAXB) {
        int v = addRoom('v', 7); rooms[v].hidden = true;
        boxes.push_back({INF, 'v', r, r});
        start.p[boxes.size() - 1] = Pos{};
        grow(); infOf[r] = (int)boxes.size() - 1; infSpawn[r] = Pos{(int8_t)v, 3, 3};
      }
      if (epsOf[r] < 0 && twins && boxes.size() < MAXB) {
        int v = addRoom('w', 7); rooms[v].hidden = true;
        int e = addRoom('e', 5); rooms[e].hidden = true;
        frame(rooms[e], 15);
        boxes.push_back({EPS, 'e', e, r});
        start.p[boxes.size() - 1] = Pos{};
        grow(); epsOf[r] = (int)boxes.size() - 1; boxOf[e] = (int)boxes.size() - 1;
        epsSpawn[r] = Pos{(int8_t)v, 3, 3};
      }
    }
  }
  void grow() {
    size_t nr = rooms.size();
    boxOf.resize(nr, -1); infOf.resize(nr, -1); epsOf.resize(nr, -1);
    infSpawn.resize(nr, Pos{}); epsSpawn.resize(nr, Pos{});
  }
  // Wall frame with doorways; bit d opens the side facing direction d.
  static void frame(Room& r, int doors) {
    int n = r.n, m = n / 2;
    for (int i = 0; i < n; i++) r.wall[i] = r.wall[(n - 1) * n + i] = r.wall[i * n] = r.wall[i * n + n - 1] = 1;
    if (doors & 1) r.wall[m] = 0;
    if (doors & 2) r.wall[m * n + n - 1] = 0;
    if (doors & 4) r.wall[(n - 1) * n + m] = 0;
    if (doors & 8) r.wall[m * n] = 0;
  }
};

class Sim {
 public:
  const Level& L;
  State s;
  Events ev;
  explicit Sim(const Level& l) : L(l), s(l.start) {}

  bool step(int d) {
    chainN = 0;
    return move(0, d);
  }

  bool solved() const {
    for (auto& g : L.goals) {
      int b = at(g.p.r, g.p.x, g.p.y);
      if (b < 0 || !matches(L.boxes[b], g.type)) return false;
    }
    return true;
  }
  static bool matches(const Box& b, char t) {
    switch (t) {
      case '@': return b.kind == PLAYER;
      case '*': return b.kind == CRATE;
      case '%': return b.kind == GREEN;
      default: return b.name == t && b.kind == ROOM;
    }
  }
  int at(int r, int x, int y) const {
    for (size_t i = 0; i < L.boxes.size(); i++)
      if (s.p[i].r == r && s.p[i].x == x && s.p[i].y == y) return (int)i;
    return -1;
  }

 private:
  int chain[MAXB]; int chainN = 0;

  struct Visit { int v[MAXR]; int n = 0; bool eps = false; };

  // Contents only: the player inside does not weigh the box down.
  bool stuckByWeight(int e) const {
    if (!L.boxes[e].heavy || !L.rules.heavy) return false;
    for (size_t i = 1; i < L.boxes.size(); i++) if (s.p[i].r == L.boxes[e].inner) return true;
    return false;
  }

  bool move(int e, int d) {
    if (stuckByWeight(e)) return false;
    chain[chainN++] = e;
    Pos t; int exits = 0, infs = 0;
    bool ok = target(e, d, t, exits, infs);
    if (ok) {
      Visit vis;
      ok = into(e, t, d, false, vis);
    }
    chainN--;
    if (ok) {
      ev.exit += exits; ev.inf += infs;
      if (e) { ev.push++; ev.boxexit += exits; }
    }
    return ok;
  }

  bool target(int e, int d, Pos& t, int& exits, int& infs) {
    t = s.p[e];
    t.x += DX[d]; t.y += DY[d];
    int seen[MAXR], n = 0; bool used = false;
    while (true) {
      int sz = L.rooms[t.r].n;
      if (t.x >= 0 && t.y >= 0 && t.x < sz && t.y < sz) return true;
      if (!(e ? L.rules.boxExit : L.rules.playerExit)) return false;
      int hit = -1;
      for (int i = 0; i < n; i++) if (seen[i] == t.r) { hit = i; break; }
      if (hit >= 0) {
        if (used || !L.rules.inf) return false;
        used = true; infs++;
        int q = -1;
        for (int i = hit; i < n; i++) { int b = L.infOf[seen[i]]; if (b >= 0 && s.p[b].r >= 0) { q = seen[i]; break; } }
        if (q < 0) {
          q = t.r;
          int b = L.infOf[q];
          if (b < 0) return false;
          s.p[b] = L.infSpawn[q];
        }
        t = s.p[L.infOf[q]];
        n = 0;
      } else {
        seen[n++] = t.r;
        int b = L.boxOf[t.r];
        if (b < 0 || s.p[b].r < 0) return false;
        exits++;
        t = s.p[b];
      }
      t.x += DX[d]; t.y += DY[d];
    }
  }

  int rank(int b) const { return L.boxes[b].kind == GREEN ? 2 : (L.boxes[b].kind == ROOM || L.boxes[b].kind == TWIN) ? 1 : 0; }

  // True when room r sits somewhere inside box b.
  bool holds(int b, int r) const {
    if (L.boxes[b].kind != ROOM && L.boxes[b].kind != EPS) return false;
    for (int i = 0; i < MAXR && r >= 0; i++) {
      int o = L.boxOf[r];
      if (o < 0) return false;
      if (o == b) return true;
      r = s.p[o].r;
    }
    return false;
  }

  bool into(int e, Pos t, int d, bool entered, Visit& vis) {
    if (L.rooms[t.r].w(t.x, t.y)) return false;
    int o = at(t.r, t.x, t.y);
    if (o < 0) { s.p[e] = t; return true; }
    if (o == e) return false;
    if (o == chain[0]) { s.p[e] = t; return true; }
    for (int i = 1; i < chainN; i++) if (chain[i] == o) return false;

    if (entered && L.rules.eat && rank(e) > 0 && o != 0 && L.boxes[o].kind != INF && L.boxes[o].kind != EPS) {
      int lose = rank(o) > rank(e) ? e : o;
      bool self = false;
      int in = L.boxes[o].inner;
      for (int i = 0; i < vis.n; i++) if (vis.v[i] == in) self = true;
      if (!self && !holds(lose, s.p[0].r) && !holds(lose, t.r)) {
        s.p[lose] = Pos{};
        if (lose == o) s.p[e] = t;
        ev.eat++;
        return true;
      }
    }
    bool weighed = stuckByWeight(o);
    if (move(o, d)) { s.p[e] = t; return true; }

    int in = L.boxes[o].inner;
    if (in < 0 || !(e ? L.rules.boxEnter : L.rules.playerEnter)) return false;
    bool usedEps = false;
    for (int i = 0; i < vis.n; i++) if (vis.v[i] == in) {
      if (vis.eps || !L.rules.eps) return false;
      int q = -1;
      for (int j = i; j < vis.n; j++) { int b = L.epsOf[vis.v[j]]; if (b >= 0 && s.p[b].r >= 0) { q = vis.v[j]; break; } }
      if (q < 0) {
        q = in;
        if (L.epsOf[q] < 0) return false;
        s.p[L.epsOf[q]] = L.epsSpawn[q];
      }
      in = L.boxes[L.epsOf[q]].inner;
      vis.eps = usedEps = true; vis.n = 0;
      break;
    }
    vis.v[vis.n++] = in;
    int n = L.rooms[in].n, m = n / 2;
    Pos c{(int8_t)in, (int8_t)(d == 1 ? 0 : d == 3 ? n - 1 : m), (int8_t)(d == 2 ? 0 : d == 0 ? n - 1 : m)};
    if (!into(e, c, d, true, vis)) return false;
    ev.enter++; if (e) ev.boxenter++;
    if (weighed) ev.heavy++;
    if (usedEps) ev.eps++;
    return true;
  }
};

// ---- level text -------------------------------------------------------------

struct RawLevel {
  std::string id;
  std::vector<std::pair<char, std::vector<std::string>>> rooms;
  std::vector<std::array<char, 3>> decls;            // glyph, kind(t,i,e), room
  std::string heavy;  // names of the heavy boxes
  std::vector<std::tuple<char, int, int, char>> over;  // room, x, y, goal
  std::string solution;
};

inline std::vector<RawLevel> readRaw(std::istream& in) {
  std::vector<RawLevel> out;
  std::string line;
  while (std::getline(in, line)) {
    while (!line.empty() && (line.back() == '\r' || line.back() == ' ')) line.pop_back();
    if (line.empty() || line[0] == ';') continue;
    std::istringstream ss(line);
    std::string k; ss >> k;
    if (k == "level") { out.emplace_back(); ss >> out.back().id; }
    else if (k == "room") { char c; ss >> c; out.back().rooms.push_back({c, {}}); }
    else if (k == "twin" || k == "inf" || k == "eps") { char g, r; ss >> g >> r; out.back().decls.push_back({g, k[0], r}); }
    else if (k == "heavy") { char c; ss >> c; out.back().heavy += c; }
    else if (k == "over") { char r, g; int x, y; ss >> r >> x >> y >> g; out.back().over.push_back({r, x, y, g}); }
    else if (k == "side") {}  // only the menus care
    else if (k == "solution") ss >> out.back().solution;
    else out.back().rooms.back().second.push_back(line);
  }
  return out;
}

inline Level build(const RawLevel& raw) {
  Level L;
  L.id = raw.id; L.solution = raw.solution;
  for (auto& [c, rows] : raw.rooms) {
    int r = L.addRoom(c, (int)rows.size());
    for (int y = 0; y < (int)rows.size(); y++) for (int x = 0; x < (int)rows.size(); x++)
      L.rooms[r].wall[y * rows.size() + x] = rows[y][x] == '#';
  }
  auto decl = [&](char g) -> const std::array<char, 3>* { for (auto& d : raw.decls) if (d[0] == g) return &d; return nullptr; };
  std::vector<std::pair<Box, Pos>> bs;
  for (size_t r = 0; r < raw.rooms.size(); r++) {
    auto& rows = raw.rooms[r].second;
    for (int y = 0; y < (int)rows.size(); y++) for (int x = 0; x < (int)rows.size(); x++) {
      char c = rows[y][x];
      Pos p{(int8_t)r, (int8_t)x, (int8_t)y};
      if (c == '#' || c == '.') continue;
      if (c == 'p') bs.insert(bs.begin(), {Box{PLAYER, 'p', -1, -1}, p});
      else if (c == 'y') bs.push_back({Box{CRATE, 'y', -1, -1}, p});
      else if (c == 'g') bs.push_back({Box{GREEN, 'g', -1, -1}, p});
      else if (c == '@' || c == '*' || c == '%') L.goals.push_back({p, c});
      else if (c >= 'a' && c <= 'f') L.goals.push_back({p, (char)(c - 32)});
      else if (auto d = decl(c)) {
        int ref = L.find((*d)[2]);
        if ((*d)[1] == 't') bs.push_back({Box{TWIN, c, ref, -1}, p});
        if ((*d)[1] == 'i') bs.push_back({Box{INF, c, ref, ref}, p});
        if ((*d)[1] == 'e') bs.push_back({Box{EPS, c, L.find(c), ref}, p});
      } else bs.push_back({Box{ROOM, c, L.find(c), -1, raw.heavy.find(c) != std::string::npos}, p});
    }
  }
  for (auto& [r, x, y, g] : raw.over) L.goals.push_back({Pos{(int8_t)L.find(r), (int8_t)x, (int8_t)y}, (g >= 'a' && g <= 'f') ? (char)(g - 32) : g});
  for (size_t i = 0; i < bs.size(); i++) { L.boxes.push_back(bs[i].first); L.start.p[i] = bs[i].second; }
  L.finish();
  return L;
}

// ---- search -----------------------------------------------------------------

struct Key {
  uint64_t a, b;
  bool operator==(const Key& o) const { return a == o.a && b == o.b; }
};
struct KeyHash { size_t operator()(const Key& k) const { return k.a ^ (k.b * 0x9E3779B97F4A7C15ull); } };

inline Key keyOf(const Level& L, const State& s) {
  uint16_t v[MAXB]; int n = (int)L.boxes.size();
  for (int i = 0; i < n; i++) v[i] = s.p[i].r < 0 ? 0xFFFF : (uint16_t)(s.p[i].r * 128 + s.p[i].y * 11 + s.p[i].x);
  // crates are interchangeable, and so are greens
  for (Kind k : {CRATE, GREEN})
    for (int i = 0; i < n; i++) if (L.boxes[i].kind == k)
      for (int j = i + 1; j < n; j++) if (L.boxes[j].kind == k && v[j] < v[i]) std::swap(v[i], v[j]);
  uint64_t a = 1469598103934665603ull, b = 0x2545F4914F6CDD1Dull;
  for (int i = 0; i < n; i++) {
    a = (a ^ v[i]) * 1099511628211ull; a ^= a >> 29;
    b = (b + v[i]) * 0xD6E8FEB86659FD93ull; b ^= b >> 32;
  }
  return {a, b};
}

struct Search {
  std::vector<State> st;
  std::vector<int32_t> parent;
  std::vector<uint8_t> dir;
  std::vector<uint16_t> depth;
  int goal = -1;
  bool capped = false;
  std::string path(int i) const {
    std::string s;
    while (parent[i] >= 0) { s += DN[dir[i]]; i = parent[i]; }
    std::reverse(s.begin(), s.end());
    return s;
  }
};

inline Search bfs(const Level& L, size_t cap, bool stopAtGoal) {
  Search R;
  std::unordered_map<Key, int, KeyHash> seen;
  seen.reserve(std::min<size_t>(cap, 1 << 16));
  R.st.push_back(L.start); R.parent.push_back(-1); R.dir.push_back(0); R.depth.push_back(0);
  seen[keyOf(L, L.start)] = 0;
  Sim sim(L);
  for (size_t h = 0; h < R.st.size(); h++) {
    for (int d = 0; d < 4; d++) {
      sim.s = R.st[h];
      if (!sim.step(d)) continue;
      if (!seen.emplace(keyOf(L, sim.s), (int)R.st.size()).second) continue;
      R.st.push_back(sim.s); R.parent.push_back((int)h); R.dir.push_back(d); R.depth.push_back(R.depth[h] + 1);
      if (stopAtGoal && sim.solved()) { R.goal = (int)R.st.size() - 1; return R; }
      if (R.st.size() >= cap) { R.capped = true; return R; }
    }
  }
  return R;
}

inline Events replay(const Level& L, const std::string& sol, bool* ok = nullptr) {
  Sim sim(L);
  for (char c : sol) sim.step((int)(strchr(DN, c) - DN));
  if (ok) *ok = sim.solved();
  return sim.ev;
}
