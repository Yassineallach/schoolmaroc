// Boxwards rules, C++ side. Must stay in step with src/core/puzzle.gd;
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

enum Kind : uint8_t { PLAYER, CRATE, ROOM, TWIN, INF, EPS, WALL };
constexpr int MAXB = 22, MAXR = 34, DEGREES = 3, LOOPS = 8;
constexpr int DX[4] = {0, 1, 0, -1}, DY[4] = {-1, 0, 1, 0};
constexpr char DN[5] = "urdl";
constexpr int mirrored(int d) { return d & 1 ? 4 - d : d; }

struct Pos {
  int8_t r = -1, x = 0, y = 0;
  bool operator==(const Pos& o) const { return r == o.r && x == o.x && y == o.y; }
};

struct Room {
  char name = '?';
  int n = 0;
  int ox = 0, oy = 0, wd = 0, ht = 0;  // the part that is the room; a long box is padded to a square
  std::vector<uint8_t> wall;
  bool hidden = false;  // built on demand by a paradox
  bool w(int x, int y) const { return wall[y * n + x]; }
  bool has(int x, int y) const { return x >= ox && y >= oy && x < ox + wd && y < oy + ht; }
  bool edge(int x, int y) const { return has(x, y) && (x == ox || y == oy || x == ox + wd - 1 || y == oy + ht - 1); }
};

struct Goal {
  Pos p;
  char type;  // '@' the player, '*' any other box
};

struct Box {
  Kind kind;
  char name;
  int inner = -1;  // room you land in when entering, -1 when it has none
  int ref = -1;    // room whose paradox this resolves (INF, EPS)
  bool eyes = false;   // a player stuck against it takes it over
  int degree = 1;      // INF, EPS: how many endless loops deep
  bool turns() const { return kind != CRATE && kind != INF && kind != WALL; }  // mirroring shows
};

struct State {
  std::array<Pos, MAXB> p;
  uint32_t flip = 0;            // one bit per box: mirrored left to right
  int8_t who[2] = {0, -1};      // the boxes the player is in charge of
  bool flipped(int b) const { return flip >> b & 1; }
  bool controlled(int b) const { return who[0] == b || who[1] == b; }
};

enum Event { PUSH, ENTER, BOXENTER, EXIT, BOXEXIT, EAT, INFOUT, EPSIN, SIDE, CROSS, ASIDE, FLIP, POSSESS, INFOUT2, EPSIN2, EXTRUDE, INNER, SWAP, EVENTS };
constexpr const char* EVENT_NAMES[EVENTS] = {"push", "enter", "boxenter", "exit", "boxexit", "eat", "inf", "eps", "side", "cross", "aside", "flip", "possess", "inf2", "eps2", "extrude", "innerpush", "swap"};
struct Events {
  std::array<int, EVENTS> n{};
  int& operator[](int e) { return n[e]; }
  int operator[](int e) const { return n[e]; }
};

// Every rule can be switched off, to find out what a level cannot do without.
struct Rules {
  std::array<bool, EVENTS> on;
  Rules() { on.fill(true); }
};

struct Level {
  std::string id;
  std::vector<Room> rooms;
  std::vector<Box> boxes;
  std::vector<Goal> goals;
  std::vector<int> boxOf;           // room -> its real box, or -1
  using ByDegree = std::array<int, DEGREES + 1>;
  std::vector<ByDegree> infOf, epsOf;  // room, degree -> paradox box index, or -1
  std::vector<Pos> spawn;              // box -> where a paradox makes it appear
  State start;
  std::string solution;
  Rules rules;
  bool enterFirst = false, extrude = false, innerPush = false;  // appendix rules

  int addRoom(char name, int n) {
    Room r;
    r.name = name; r.n = r.wd = r.ht = n; r.wall.assign(n * n, 0);
    rooms.push_back(r);
    return (int)rooms.size() - 1;
  }
  int find(char name) const {
    for (size_t i = 0; i < rooms.size(); i++) if (rooms[i].name == name) return (int)i;
    return -1;
  }

  // Index lookups, plus hidden paradox boxes for the first degree each room lacks.
  void finish() {
    ByDegree none; none.fill(-1);
    boxOf.assign(rooms.size(), -1); infOf.assign(rooms.size(), none); epsOf.assign(rooms.size(), none);
    std::vector<int> roomBoxes;
    bool loops = false;
    for (size_t i = 0; i < boxes.size(); i++) {
      auto& b = boxes[i];
      if (b.kind == ROOM || b.kind == EPS) { boxOf[b.inner] = (int)i; roomBoxes.push_back(b.inner); }
      if (b.kind == INF) infOf[b.ref][b.degree] = (int)i;
      if (b.kind == EPS) epsOf[b.ref][b.degree] = (int)i;
      if (b.kind == TWIN) loops = true;
    }
    for (int r : roomBoxes) {  // a room somewhere inside itself
      int at = r;
      for (size_t i = 0; i < rooms.size() && at >= 0; i++) {
        at = boxOf[at] < 0 ? -1 : start.p[boxOf[at]].r;
        if (at == r) loops = true;
      }
    }
    for (int r : roomBoxes) {
      int deg = 1;
      while (deg <= DEGREES && infOf[r][deg] >= 0) deg++;
      if (deg <= DEGREES && boxes.size() < MAXB) {
        int v = addRoom('v', 7); rooms[v].hidden = true;
        infOf[r][deg] = appear({INF, 'v', -1, r}, deg, v);
      }
      deg = 1;
      while (deg <= DEGREES && epsOf[r][deg] >= 0) deg++;
      if (deg <= DEGREES && loops && boxes.size() < MAXB) {
        int v = addRoom('w', 7); rooms[v].hidden = true;
        int e = addRoom('e', 5); rooms[e].hidden = true;
        frame(rooms[e], 15);
        int b = appear({EPS, 'e', e, r}, deg, v);
        epsOf[r][deg] = b; boxOf[e] = b;
      }
    }
    spawn.resize(boxes.size());
  }
  int appear(Box b, int degree, int v) {
    b.degree = degree;
    boxes.push_back(b);
    int i = (int)boxes.size() - 1;
    start.p[i] = Pos{};
    spawn.resize(boxes.size());
    spawn[i] = Pos{(int8_t)v, 3, 3};
    ByDegree none; none.fill(-1);
    boxOf.resize(rooms.size(), -1); infOf.resize(rooms.size(), none); epsOf.resize(rooms.size(), none);
    return i;
  }
  // Pad a room so that only wd by ht cells in its middle are left.
  static void narrow(Room& r, int wd, int ht) {
    r.wd = wd; r.ht = ht; r.ox = (r.n - wd) / 2; r.oy = (r.n - ht) / 2;
    for (int y = 0; y < r.n; y++) for (int x = 0; x < r.n; x++) if (!r.has(x, y)) r.wall[y * r.n + x] = 1;
  }
  // Wall frame with doorways; bit d opens the side facing direction d.
  static void frame(Room& r, int doors) {
    int n = r.n, x1 = r.ox + r.wd - 1, y1 = r.oy + r.ht - 1, mx = r.ox + r.wd / 2, my = r.oy + r.ht / 2;
    for (int y = r.oy; y <= y1; y++) for (int x = r.ox; x <= x1; x++) if (r.edge(x, y)) r.wall[y * n + x] = 1;
    if (doors & 1) r.wall[r.oy * n + mx] = 0;
    if (doors & 2) r.wall[my * n + x1] = 0;
    if (doors & 4) r.wall[y1 * n + mx] = 0;
    if (doors & 8) r.wall[my * n + r.ox] = 0;
  }
};

// How far along a side something is, from 0 to 1, kept exact.
struct Along {
  int64_t a = 1, b = 2;
  bool operator==(const Along& o) const { return a * o.b == o.a * b; }
};

class Sim {
 public:
  const Level& L;
  State s;
  Events ev;
  explicit Sim(const Level& l) : L(l), s(l.start) {}

  // Players move in turn. One that an earlier player already carried along stays put.
  bool step(int d) {
    bool any = false;
    moved = 0;
    for (int c = 0; c < 2; c++) {
      int e = s.who[c];
      if (e < 0 || moved >> e & 1) continue;
      active = c; chainN = 0; pinned = false;
      const State before = s;
      const Events evb = ev;
      if (move(e, s.flipped(e) ? mirrored(d) : d) && handOver(before)) any = true;
      else { s = before; ev = evb; }
    }
    return any;
  }

  bool holdsItself(const State& t, size_t b) const { return L.boxes[b].kind == ROOM && t.p[b].r == L.boxes[b].inner; }
  // Not a rule of the game, but an idea levels are made around: a room that held itself no longer does,
  // and one that did not now does. False when that is switched off.
  bool handOver(const State& before) {
    for (size_t b = 0; b < L.boxes.size(); b++) {
      if (!holdsItself(s, b) || holdsItself(before, b) || holdsItself(L.start, b)) continue;
      for (size_t a = 0; a < L.boxes.size(); a++) if (holdsItself(L.start, a) && !holdsItself(s, a)) {
        if (!L.rules.on[SWAP]) return false;
        ev[SWAP]++;
        return true;
      }
    }
    return true;
  }

  bool solved() const {
    for (auto& g : L.goals) {
      int b = at(g.p.r, g.p.x, g.p.y);
      if (b < 0 || !matches(b, g.type)) return false;
    }
    return true;
  }
  // Face goals want a box the player is in charge of. Plain goals take any other box.
  bool matches(int b, char t) const {
    return L.boxes[b].kind != WALL && s.controlled(b) == (t == '@');
  }
  int at(int r, int x, int y) const {
    for (size_t i = 0; i < L.boxes.size(); i++)
      if (s.p[i].r == r && s.p[i].x == x && s.p[i].y == y) return (int)i;
    return -1;
  }

 private:
  enum Result { STUCK, MOVED, SHOVED };  // SHOVED: the room gave way, the movers stay where they are
  int chain[MAXB + 4]; int chainN = 0;
  int active = 0;
  uint32_t moved = 0;
  bool pinned = false;  // the first pusher is not leaving its cell

  struct Trip {
    Pos to; int d = 0;
    Along f;
    bool flip = false, looped = false;
    int outer = -1;  // the last box climbed out of
    int8_t loops[LOOPS]; int loopN = 0;  // the rooms each endless way in came back to
    struct Seen { int8_t room; int8_t d; Along f; } seen[24];
    int n = 0;
  };

  bool inChain(int b) const {
    for (int i = 0; i < chainN; i++) if (chain[i] == b) return true;
    return false;
  }

  Result move(int e, int d) {
    if (L.boxes[e].kind == WALL && chainN) return STUCK;
    const State before = s;
    chain[chainN++] = e;
    Trip tr; tr.d = d;
    Result r = leave(e, tr) ? into(e, tr) : STUCK;
    if (r == STUCK && L.extrude && L.rules.on[EXTRUDE] && tr.outer >= 0 && !tr.looped) { s = before; r = extrude(e, tr); }
    chainN--;
    if (r == MOVED && chainN) ev[PUSH]++;
    return r;
  }

  // The box an endless loop through room r leads to. Each time one step comes back to the
  // same room it goes one degree further.
  template <class Known>
  int wayOutOfLoop(const Known& known, int r, int8_t* loops, int& n, int first, int further) {
    if (n >= LOOPS) return -1;
    loops[n++] = (int8_t)r;
    int degree = (int)std::count(loops, loops + n, (int8_t)r);
    if (degree > DEGREES || !L.rules.on[first] || (degree > 1 && !L.rules.on[further])) return -1;
    int b = known[r][degree];
    if (b < 0) return -1;
    if (s.p[b].r < 0) s.p[b] = L.spawn[b];
    ev[degree > 1 ? further : first]++;
    return b;
  }

  // Find the cell the step leads to, climbing out through as many boxes as needed.
  bool leave(int e, Trip& tr) {
    Pos t = s.p[e];
    int seen[MAXR], n = 0, loopN = 0;
    int8_t loops[LOOPS];
    while (true) {
      auto& R = L.rooms[t.r];
      Pos to{t.r, (int8_t)(t.x + DX[tr.d]), (int8_t)(t.y + DY[tr.d])};
      if (R.has(to.x, to.y)) { tr.to = to; return true; }
      if (!L.rules.on[e == s.who[active] ? EXIT : BOXEXIT]) return false;
      if (std::find(seen, seen + n, t.r) != seen + n) {
        // Climbing out came back to a room it has left: the endless way out of that room.
        int b = wayOutOfLoop(L.infOf, t.r, loops, loopN, INFOUT, INFOUT2);
        if (b < 0) return false;
        t = s.p[b]; n = 0; tr.f = Along{}; tr.looped = true;
      } else {
        seen[n++] = t.r;
        int b = L.boxOf[t.r];
        if (b < 0 || s.p[b].r < 0) return false;
        int i = tr.d & 1 ? t.y - R.oy : t.x - R.ox;
        if (2 * i + 1 != (tr.d & 1 ? R.ht : R.wd)) {  // a doorway that only lets things out
          if (!L.rules.on[SIDE]) return false;
          ev[SIDE]++;
        }
        tr.f = {i * tr.f.b + tr.f.a, tr.f.b * (tr.d & 1 ? R.ht : R.wd)};
        if (s.flipped(b) && !turn(tr)) return false;
        ev[EXIT]++;
        if (chainN > 1) ev[BOXEXIT]++;
        tr.outer = b;
        t = s.p[b];
      }
    }
  }

  // Going through the side of a mirrored box swaps left and right.
  bool turn(Trip& tr) {
    if (!L.rules.on[FLIP]) return false;
    ev[FLIP]++;
    tr.flip = !tr.flip;
    if (tr.d & 1) tr.d = mirrored(tr.d);
    else tr.f.a = tr.f.b - tr.f.a;
    return true;
  }

  void place(int e, const Trip& tr) {
    s.p[e] = tr.to;
    if (tr.flip && L.boxes[e].turns()) s.flip ^= 1u << e;
    moved |= 1u << e;
  }

  Result into(int e, const Trip& tr) {
    Pos t = tr.to;
    if (L.rooms[t.r].w(t.x, t.y)) return shove(e, tr);
    int o = at(t.r, t.x, t.y);
    if (o < 0) { place(e, tr); return MOVED; }
    if (o == e) return STUCK;
    if (inChain(o)) {
      if (o != chain[0] || pinned) return STUCK;
      place(e, tr);  // the first pusher is on its way out of this cell
      return MOVED;
    }
    const State before = s;  // a failed try may have made a paradox box appear
    const Events evb = ev;
    auto undo = [&] { s = before; ev = evb; };
    auto push = [&] {
      Result r = move(o, tr.d);
      if (r == MOVED) place(e, tr);
      return r;
    };
    auto go = [&] {
      if (!L.rules.on[chainN > 1 ? BOXENTER : ENTER]) return STUCK;
      Result r = enter(e, o, tr);
      if (r == MOVED) {
        ev[ENTER]++;
        if (chainN > 1) ev[BOXENTER]++;
      }
      return r;
    };
    Result r;
    if (!L.enterFirst) { r = push(); if (r) return r; undo(); }
    r = go(); if (r) return r; undo();
    r = swallow(e, o, tr); if (r) return r; undo();
    if (L.enterFirst) { r = push(); if (r) return r; undo(); }
    if (chainN == 1 && L.boxes[o].eyes && !s.controlled(o) && L.rules.on[POSSESS]) {
      s.who[active] = (int8_t)o;
      ev[POSSESS]++;
      return MOVED;
    }
    return STUCK;
  }

  // Box e goes into box o.
  Result enter(int e, int o, Trip tr) {
    int in = L.boxes[o].inner;
    if (in < 0) return STUCK;
    if (tr.outer >= 0 && tr.n == 0) {
      if (!L.rules.on[CROSS]) return STUCK;
      ev[CROSS]++;
    }
    if (s.flipped(o) && !turn(tr)) return STUCK;
    for (int i = 0; i < tr.n; i++) if (tr.seen[i].room == in && tr.seen[i].d == tr.d && tr.seen[i].f == tr.f) {
      // The way in leads back to a doorway it has been through: the endless way into that room.
      int b = wayOutOfLoop(L.epsOf, in, tr.loops, tr.loopN, EPSIN, EPSIN2);
      if (b < 0) return STUCK;
      in = L.boxes[b].inner;
      tr.n = 0; tr.f = Along{};
      break;
    }
    if (tr.n >= 24) return STUCK;
    if (!(tr.f == Along{})) { if (!L.rules.on[ASIDE]) return STUCK; ev[ASIDE]++; }
    tr.seen[tr.n++] = {(int8_t)in, (int8_t)tr.d, tr.f};
    auto& R = L.rooms[in];
    int n = tr.d & 1 ? R.ht : R.wd;
    int i = (int)std::min<int64_t>(tr.f.a * n / tr.f.b, n - 1);
    tr.f.a = tr.f.a * n - i * tr.f.b;
    tr.to = Pos{(int8_t)in, (int8_t)(R.ox + (tr.d == 1 ? 0 : tr.d == 3 ? R.wd - 1 : i)), (int8_t)(R.oy + (tr.d == 2 ? 0 : tr.d == 0 ? R.ht - 1 : i))};
    return into(e, tr);
  }

  // Box e is stuck against o, so o goes into e instead, through the side that touches it.
  Result swallow(int e, int o, const Trip& tr) {
    if (!L.rules.on[EAT] || L.boxes[e].inner < 0 || L.boxes[o].kind == WALL) return STUCK;
    if (tr.flip) s.flip ^= 1u << e;
    Trip other; other.d = (tr.d + 2) % 4;
    chain[chainN++] = o;
    Result r = enter(o, e, other);
    chainN--;
    if (r != MOVED) return STUCK;
    if (tr.flip) s.flip ^= 1u << e;
    place(e, tr);
    ev[EAT]++;
    return MOVED;
  }

  // Appendix: leaning on a wall from inside moves the box you are in.
  Result shove(int e, const Trip& tr) {
    if (!L.innerPush || !L.rules.on[INNER] || tr.to.r != s.p[e].r) return STUCK;
    int b = L.boxOf[tr.to.r];
    if (b < 0 || s.p[b].r < 0 || inChain(b)) return STUCK;
    bool was = pinned; pinned = true;
    Result r = move(b, s.flipped(b) ? mirrored(tr.d) : tr.d);
    pinned = was;
    if (!r) return STUCK;
    ev[INNER]++;
    return SHOVED;
  }

  // Appendix: no room outside the doorway, so the box backs off and leaves the mover in its cell.
  Result extrude(int e, const Trip& tr) {
    int b = tr.outer;
    if (inChain(b)) return STUCK;
    Pos cell = s.p[b];
    bool was = pinned; pinned = true;
    Result r = move(b, (tr.d + 2) % 4);
    pinned = was;
    if (r != MOVED || at(cell.r, cell.x, cell.y) >= 0) return STUCK;
    Trip out = tr; out.to = cell;
    place(e, out);
    ev[EXTRUDE]++;
    return MOVED;
  }
};

// ---- level text -------------------------------------------------------------

struct RawLevel {
  std::string id;
  std::vector<std::pair<char, std::vector<std::string>>> rooms;
  std::vector<std::array<char, 4>> decls;            // glyph, kind(t,i,e), room, degree
  std::string flip, eyes, player;  // names of the boxes with these marks
  std::vector<std::string> rules;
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
    else if (k == "twin" || k == "inf" || k == "eps") { char g, r, n = '1'; ss >> g >> r; if (!(ss >> n)) n = '1'; out.back().decls.push_back({g, k[0], r, n}); }
    else if (k == "flip") { char c; ss >> c; out.back().flip += c; }
    else if (k == "eyes") { char c; ss >> c; out.back().eyes += c; }
    else if (k == "player") { char c; ss >> c; out.back().player += c; }
    else if (k == "rule") { std::string c; ss >> c; out.back().rules.push_back(c); }
    else if (k == "over") { char r, g; int x, y; ss >> r >> x >> y >> g; out.back().over.push_back({r, x, y, g}); }
    else if (k == "side" || k == "style" || k == "title") {}  // only the game cares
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
      L.rooms[r].wall[y * rows.size() + x] = rows[y][x] == '#' || rows[y][x] == '=';
    int x0 = 99, y0 = 99, x1 = -1, y1 = -1;
    for (int y = 0; y < (int)rows.size(); y++) for (int x = 0; x < (int)rows.size(); x++) if (rows[y][x] != '=')
      x0 = std::min(x0, x), y0 = std::min(y0, y), x1 = std::max(x1, x), y1 = std::max(y1, y);
    auto& R = L.rooms[r];
    R.ox = x0; R.oy = y0; R.wd = x1 - x0 + 1; R.ht = y1 - y0 + 1;
  }
  auto decl = [&](char g) -> const std::array<char, 4>* { for (auto& d : raw.decls) if (d[0] == g) return &d; return nullptr; };
  std::vector<std::pair<Box, Pos>> bs;
  int players = 0;
  for (size_t r = 0; r < raw.rooms.size(); r++) {
    auto& rows = raw.rooms[r].second;
    for (int y = 0; y < (int)rows.size(); y++) for (int x = 0; x < (int)rows.size(); x++) {
      char c = rows[y][x];
      Pos p{(int8_t)r, (int8_t)x, (int8_t)y};
      if (c == '#' || c == '.' || c == '=') continue;
      if (c == 'p') bs.insert(bs.begin() + players++, {Box{PLAYER, 'p'}, p});
      else if (c == 'z') bs.push_back({Box{CRATE, 'z'}, p});
      else if (c == 'w') bs.push_back({Box{WALL, 'w'}, p});
      else if (c == 'y') bs.push_back({Box{CRATE, 'y'}, p});
      else if (c == '@' || c == '*') L.goals.push_back({p, c});
      else if (auto d = decl(c)) {
        int ref = L.find((*d)[2]);
        bool deg = (*d)[1] != 't';
        if ((*d)[1] == 't') bs.push_back({Box{TWIN, c, ref, -1}, p});
        if ((*d)[1] == 'i') bs.push_back({Box{INF, c, -1, ref}, p});
        if ((*d)[1] == 'e') bs.push_back({Box{EPS, c, L.find(c), ref}, p});
        if (deg) bs.back().first.degree = (*d)[3] - '0';
      } else bs.push_back({Box{ROOM, c, L.find(c), -1}, p});
    }
  }
  for (auto& [r, x, y, g] : raw.over) L.goals.push_back({Pos{(int8_t)L.find(r), (int8_t)x, (int8_t)y}, g});
  int minds = 0;
  for (size_t i = 0; i < bs.size(); i++) {
    Box b = bs[i].first;
    b.eyes = b.kind == PLAYER || b.name == 'z' || b.name == 'w' || raw.eyes.find(b.name) != std::string::npos || raw.player.find(b.name) != std::string::npos;
    L.boxes.push_back(b);
    L.start.p[i] = bs[i].second;
    if (raw.flip.find(b.name) != std::string::npos && b.turns()) L.start.flip |= 1u << i;
    if (minds < 2 && (b.kind == PLAYER || raw.player.find(b.name) != std::string::npos)) L.start.who[minds++] = (int8_t)i;
  }
  for (auto& k : raw.rules) {
    if (k == "enterfirst") L.enterFirst = true;
    if (k == "extrude") L.extrude = true;
    if (k == "innerpush") L.innerPush = true;
  }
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
  // plain crates are interchangeable
  for (int i = 0; i < n; i++) if (L.boxes[i].kind == CRATE && !L.boxes[i].eyes)
    for (int j = i + 1; j < n; j++) if (L.boxes[j].kind == CRATE && !L.boxes[j].eyes && v[j] < v[i]) std::swap(v[i], v[j]);
  uint64_t a = 1469598103934665603ull, b = 0x2545F4914F6CDD1Dull;
  a ^= (uint64_t)s.flip << 16 | (uint8_t)s.who[0] << 8 | (uint8_t)s.who[1]; a *= 1099511628211ull; b += a;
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
