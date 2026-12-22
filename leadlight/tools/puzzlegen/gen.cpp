// Offline puzzle generator for Leadlight.
//
// Usage: gen <specs.txt> <level-id> <seconds> <seed>   prints one level as JSON.
//        gen walk <file>   see walk.py.
//
// Method: sample a random partition that obeys the global rules, derive clues
// that are true of it, then strip clues while the puzzle stays solvable by the
// deduction grader (which implies exactly one solution). Boards hold at most
// 128 cells, the width of a region mask.
#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <fstream>
#include <functional>
#include <iostream>
#include <map>
#include <random>
#include <set>
#include <sstream>
#include <string>
#include <unordered_map>
#include <vector>
using namespace std;
typedef uint64_t u64;
typedef unsigned __int128 Mask;
typedef vector<pair<int, int>> Cells;

static mt19937_64 rng;
static int rnd(int n) { return (int)(rng() % (u64)n); }
static int pop(Mask v) { return __builtin_popcountll((u64)v) + __builtin_popcountll((u64)(v >> 64)); }
static int low(Mask v) { return (u64)v ? __builtin_ctzll((u64)v) : 64 + __builtin_ctzll((u64)(v >> 64)); }
static double now() {
    return chrono::duration<double>(chrono::steady_clock::now().time_since_epoch()).count();
}

// shapes
static Cells normalise(Cells c) {
    int mx = 99, my = 99;
    for (auto &p : c) mx = min(mx, p.first), my = min(my, p.second);
    for (auto &p : c) p.first -= mx, p.second -= my;
    sort(c.begin(), c.end(), [](pair<int, int> a, pair<int, int> b) {
        return a.second != b.second ? a.second < b.second : a.first < b.first;
    });
    return c;
}
static Cells canon(const Cells &c) {
    Cells best;
    for (int t = 0; t < 8; t++) {
        Cells d = c;
        for (auto &p : d) {
            int x = p.first, y = p.second;
            if (t & 4) x = -x;
            for (int r = 0; r < (t & 3); r++) { int o = x; x = -y; y = o; }
            p = {x, y};
        }
        d = normalise(d);
        if (best.empty() || d < best) best = d;
    }
    return best;
}
static map<Cells, int> shapeIds;
static vector<Cells> shapes;
static int shapeId(const Cells &c) {
    Cells k = canon(c);
    auto it = shapeIds.find(k);
    if (it != shapeIds.end()) return it->second;
    int id = shapes.size();
    shapeIds[k] = id;
    shapes.push_back(k);
    return id;
}
static Cells parseShape(const string &s) {  // rows split by '/', X = filled
    Cells c;
    int x = 0, y = 0;
    for (char ch : s) {
        if (ch == '/') { y++; x = 0; continue; }
        if (ch == 'X') c.push_back({x, y});
        x++;
    }
    return c;
}
static string shapeStr(const Cells &c) {
    int w = 0, h = 0;
    for (auto &p : c) w = max(w, p.first + 1), h = max(h, p.second + 1);
    vector<string> g(h, string(w, '.'));
    for (auto &p : c) g[p.second][p.first] = 'X';
    string out;
    for (int i = 0; i < h; i++) out += (i ? "/" : "") + g[i];
    return out;
}

// spec
struct Spec {
    string id, island, name;
    char mirror = 'x';              // how random holes repeat: x mirrored, r turned, q both ways
    bool even = false;              // clues lie in mirrored pairs
    int w = 5, h = 5;
    vector<string> mask;
    int holes = 0;
    bool symmetric = true;
    int precision = 0, rlo = 0, rhi = 0, minimum = 0, maximum = 0;
    bool boxy = false, nonboxy = false, bricky = false, loopy = false, match = false, mismatch = false, sizesep = false, mingle = false;
    vector<int> bank;
    int rose = 0;
    int solitude = -1;              // share of regions that hold a plain symbol, -1 without the rule
    int lo = 0, hi = 0;             // sampling bounds; never shown to the player
    map<string, pair<int, int>> clue;  // type -> min, max kept
    int tier = 2;
    double target = 10;
    bool hidden = false;
    int maxSame = 99;
    string fold;                    // composed panes repeat: turn (quarters), half, mirror, flip, or once
    bool alike = false;             // every clue of a kind says the same
    string lay;                     // how the places of the clues repeat, when that is not how the answer does
    double load = 0;                // wanted effort of a person, see walk(). 0 grades by target instead
    int ifs = 2, wide = 24;         // most guesses ahead, most options at once
};
enum { AREA, POLY, PALI, WATCH, GEM, DELTA, INEQ, DIFF, ROSE, COMPASS, NTYPES };
static const char *TN[] = {"area", "poly", "palisade", "watch", "gemini", "delta", "ineq", "diff", "symbol", "compass"};
struct Clue { int type, a, b, n; };
// A compass packs four counts into n, one byte each: right, down, left, up. 255 is blank.
static int compassAt(int n, int d) { return n >> (8 * d) & 255; }

static vector<string> split(const string &s, char d) {
    vector<string> o; string t; stringstream ss(s);
    while (getline(ss, t, d)) o.push_back(t);
    return o;
}
static Spec parseSpec(const string &line) {
    Spec s; stringstream ss(line); string tok;
    ss >> s.id >> s.island;
    while (ss >> tok) {
        auto eq = tok.find('=');
        string k = tok.substr(0, eq), v = eq == string::npos ? "" : tok.substr(eq + 1);
        if (k == "size") sscanf(v.c_str(), "%dx%d", &s.w, &s.h);
        else if (k == "mask") { s.mask = split(v, '/'); s.h = s.mask.size(); s.w = s.mask[0].size(); for (auto &row : s.mask) if ((int)row.size() != s.w) { fprintf(stderr, "%s: uneven outline\n", s.id.c_str()); exit(2); } }
        else if (k == "holes") s.holes = stoi(v);
        else if (k == "asym") s.symmetric = false;
        else if (k == "turn") s.mirror = 'r';
        else if (k == "four") s.mirror = 'q';
        else if (k == "even") s.even = true;
        else if (k == "name") { s.name = v; replace(s.name.begin(), s.name.end(), '_', ' '); }
        else if (k == "precision") s.precision = stoi(v);
        else if (k == "range") sscanf(v.c_str(), "%d-%d", &s.rlo, &s.rhi);
        else if (k == "minimum") s.minimum = stoi(v);
        else if (k == "maximum") s.maximum = stoi(v);
        else if (k == "boxy") s.boxy = true;
        else if (k == "nonboxy") s.nonboxy = true;
        else if (k == "loopy") s.loopy = true;
        else if (k == "bricky") s.bricky = true;
        else if (k == "match") s.match = true;
        else if (k == "mismatch") s.mismatch = true;
        else if (k == "sizesep") s.sizesep = true;
        else if (k == "bank") for (auto &t : split(v, ',')) s.bank.push_back(shapeId(parseShape(t)));
        else if (k == "mingle") s.mingle = true;
        else if (k == "rose") s.rose = stoi(v);
        else if (k == "solitude") s.solitude = stoi(v);
        else if (k == "sample") sscanf(v.c_str(), "%d-%d", &s.lo, &s.hi);
        else if (k == "tier") s.tier = stoi(v);
        else if (k == "target") s.target = stod(v);
        else if (k == "maxsame") s.maxSame = stoi(v);
        else if (k == "hidden") s.hidden = true;
        else if (k == "fold") s.fold = v;
        else if (k == "alike") s.alike = true;
        else if (k == "lay") s.lay = v;
        else if (k == "load") s.load = stod(v);
        else if (k == "ifs") s.ifs = stoi(v);
        else if (k == "wide") s.wide = stoi(v);
        else { int a = 0, b = 99; sscanf(v.c_str(), "%d-%d", &a, &b); s.clue[k] = {a, b}; }
    }
    return s;
}
// board
struct Board {
    int w, h, n = 0;
    vector<int> at;            // (y*w+x) -> cell or -1
    vector<int> cx, cy;
    vector<array<int, 4>> nb;  // right, down, left, up
    vector<Mask> nbm;
    vector<array<int, 2>> edges;                 // cell pairs
    vector<array<int, 3>> epos;                  // x, y, d
    vector<array<int, 4>> verts;                 // tl tr bl br, all present
    vector<array<int, 2>> vpos;
    // Every point where lead can meet, with its share of the outline. For Bricky and Loopy.
    struct Point { int frame; Mask cells; vector<array<int, 2>> lines; };
    vector<Point> points;
    vector<array<Mask, 4>> side;  // cells further right, down, left, up
    int get(int x, int y) const { return x < 0 || y < 0 || x >= w || y >= h ? -1 : at[y * w + x]; }
    void build(int W, int H, const vector<string> &m) {
        w = W; h = H; n = 0; at.assign(w * h, -1);
        cx.clear(); cy.clear(); nb.clear(); nbm.clear(); edges.clear(); epos.clear(); verts.clear(); vpos.clear(); points.clear(); side.clear();
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (m[y][x] != '#') {
            at[y * w + x] = n++; cx.push_back(x); cy.push_back(y);
        }
        for (int i = 0; i < n; i++) {
            int x = cx[i], y = cy[i];
            array<int, 4> a = {get(x + 1, y), get(x, y + 1), get(x - 1, y), get(x, y - 1)};
            nb.push_back(a);
            Mask b = 0; for (int j : a) if (j >= 0) b |= Mask(1) << j;
            nbm.push_back(b);
            if (a[0] >= 0) edges.push_back({i, a[0]}), epos.push_back({x, y, 0});
            if (a[1] >= 0) edges.push_back({i, a[1]}), epos.push_back({x, y, 1});
        }
        for (int y = 1; y < h; y++) for (int x = 1; x < w; x++) {
            array<int, 4> v = {get(x - 1, y - 1), get(x, y - 1), get(x - 1, y), get(x, y)};
            if (v[0] >= 0 && v[1] >= 0 && v[2] >= 0 && v[3] >= 0) verts.push_back(v), vpos.push_back({x, y});
        }
        for (int y = 0; y <= h; y++) for (int x = 0; x <= w; x++) {
            int q[4] = {get(x - 1, y - 1), get(x, y - 1), get(x - 1, y), get(x, y)};
            Point p{0, 0, {}};
            for (auto &k : {make_pair(0, 1), make_pair(2, 3), make_pair(0, 2), make_pair(1, 3)}) {
                int i = q[k.first], j = q[k.second];
                if (i >= 0 && j >= 0) p.lines.push_back({i, j});
                else if (i >= 0 || j >= 0) p.frame++;
            }
            for (int i : q) if (i >= 0) p.cells |= Mask(1) << i;
            if (!p.lines.empty()) points.push_back(p);
        }
        for (int i = 0; i < n; i++) {
            array<Mask, 4> a = {0, 0, 0, 0};
            for (int j = 0; j < n; j++) {
                if (cx[j] > cx[i]) a[0] |= Mask(1) << j;
                if (cy[j] > cy[i]) a[1] |= Mask(1) << j;
                if (cx[j] < cx[i]) a[2] |= Mask(1) << j;
                if (cy[j] < cy[i]) a[3] |= Mask(1) << j;
            }
            side.push_back(a);
        }
    }
    Mask full() const { return n == 128 ? ~Mask(0) : (Mask(1) << n) - 1; }
    bool connected(Mask m) const {
        if (!m) return false;
        Mask s = Mask(1) << low(m), f = s;
        while (f) { Mask g = 0; while (f) { int i = low(f); f &= f - 1; g |= nbm[i]; } f = g & m & ~s; s |= f; }
        return s == m;
    }
    Mask dilate(Mask m) const { Mask o = 0, t = m; while (t) { int i = low(t); t &= t - 1; o |= nbm[i]; } return o & ~m; }
    Cells cells(Mask m) const { Cells c; while (m) { int i = low(m); m &= m - 1; c.push_back({cx[i], cy[i]}); } return c; }
};
static int sidePattern(const Board &b, int cell, Mask region) {
    int s = 0;
    for (int d = 0; d < 4; d++) { int j = b.nb[cell][d]; if (j < 0 || !(region >> j & 1)) s |= 1 << d; }
    int c = __builtin_popcount(s);
    if (c == 2) return (s == 5 || s == 10) ? 3 : 2;  // 2 corner, 3 straight
    return c < 2 ? c : c + 1;                         // 4 three sides, 5 all sides
}

struct Cand { Mask m, adj; int size, shape; };

struct Problem {
    const Spec &s; const Board &b;
    bool needShape = false;
    vector<Clue> clues;
    vector<int> area, poly, pali, sym;
    vector<Clue> compass;
    int symTypes = 0; vector<Mask> symMask;
    Mask held = 0;  // cells with any clue inside
    vector<Clue> edgeClues, watch;
    int lo, hi; bool sampling;
    size_t cap = 400000;
    bool overflow = false;
    vector<Cand> cands;

    Problem(const Spec &s_, const Board &b_, const vector<Clue> &c, bool samp) : s(s_), b(b_), clues(c), sampling(samp) {
        area.assign(b.n, 0); poly.assign(b.n, -1); pali.assign(b.n, -1); sym.assign(b.n, -1);
        for (auto &k : c) {
            if (k.type != WATCH && (k.type < GEM || k.type > DIFF)) held |= Mask(1) << k.a;
            if (k.type == AREA) area[k.a] = k.n;
            else if (k.type == POLY) poly[k.a] = k.n;
            else if (k.type == PALI) pali[k.a] = k.n;
            else if (k.type == ROSE) sym[k.a] = k.n;
            else if (k.type == COMPASS) compass.push_back(k);
            else if (k.type == WATCH) watch.push_back(k);
            else edgeClues.push_back(k);
        }
        for (int i = 0; i < b.n; i++) if (sym[i] >= 0) symTypes = max(symTypes, sym[i] + 1);
        symMask.assign(symTypes, 0);
        for (int i = 0; i < b.n; i++) if (sym[i] >= 0) symMask[sym[i]] |= Mask(1) << i;
        lo = 1; hi = b.n;
        if (s.precision) lo = hi = s.precision;
        if (s.rhi) lo = s.rlo, hi = s.rhi;
        if (s.minimum) lo = max(lo, s.minimum);
        if (s.maximum) hi = min(hi, s.maximum);
        if (sampling && s.hi) lo = max(lo, s.lo), hi = min(hi, s.hi);
        needShape = s.match || s.mismatch || s.mingle || !s.bank.empty() || sampling;
        for (auto &k : c) if (k.type == POLY || k.type == GEM || k.type == DELTA) needShape = true;
        auto bound = [&](auto &list) { int a = 99, z = 0; for (int i : list) a = min(a, (int)shapes[i].size()), z = max(z, (int)shapes[i].size()); lo = max(lo, a); hi = min(hi, z); };
        if (!s.bank.empty()) bound(s.bank);
    }
    // Conditions that stay broken when the region grows.
    bool growable(Mask m) const {
        if (s.solitude >= 0 && pop(m & held) > 1) return false;
        if (s.rose) for (Mask k : symMask) if (pop(m & k) > 1) return false;
        int a = 0, sz = pop(m); Mask t = m;
        while (t) {
            int i = low(t); t &= t - 1;
            int v = area[i]; if (!v && poly[i] >= 0) v = shapes[poly[i]].size();
            if (v) { if (a && a != v) return false; a = v; }
        }
        if (a && sz > a) return false;
        for (auto &k : edgeClues) if ((m >> k.a & 1) && (m >> k.b & 1)) return false;
        for (auto &k : compass) if (m >> k.a & 1) for (int d = 0; d < 4; d++)
            if (compassAt(k.n, d) != 255 && pop(m & b.side[k.a][d]) > compassAt(k.n, d)) return false;
        return true;
    }
    // A line with both sides unknown makes its point undecided. With one known side it is lead,
    // because a placed region is complete.
    template <class F> bool pointOk(const Board::Point &p, F owner) const {
        int lines = p.frame;
        for (auto &e : p.lines) {
            int x = owner(e[0]), y = owner(e[1]);
            if (x < 0 && y < 0) return true;
            lines += x != y;
        }
        return !(s.bricky && lines == 4) && !(s.loopy && lines % 2);
    }
    bool accept(Mask m, Cand &c) const {
        int sz = pop(m);
        if (sz < lo || sz > hi) return false;
        if (s.rose && symTypes) for (Mask k : symMask) if (pop(m & k) != 1) return false;
        if (s.solitude >= 0 && held && pop(m & held) != 1) return false;
        if (s.match && b.n % sz) return false;
        if (s.nonboxy) {
            int x0 = 99, y0 = 99, x1 = 0, y1 = 0;
            for (Mask t = m; t; t &= t - 1) { int i = low(t); x0 = min(x0, b.cx[i]); x1 = max(x1, b.cx[i]); y0 = min(y0, b.cy[i]); y1 = max(y1, b.cy[i]); }
            if ((x1 - x0 + 1) * (y1 - y0 + 1) == sz) return false;
        }
        for (auto &k : compass) if (m >> k.a & 1) for (int d = 0; d < 4; d++)
            if (compassAt(k.n, d) != 255 && pop(m & b.side[k.a][d]) != compassAt(k.n, d)) return false;
        if (s.bricky || s.loopy) for (auto &p : b.points)
            if ((p.cells & m) && !pointOk(p, [&](int i) { return m >> i & 1 ? 0 : -1; })) return false;
        Mask t = m;
        while (t) {
            int i = low(t); t &= t - 1;
            if (area[i] && area[i] != sz) return false;
            if (pali[i] >= 0 && sidePattern(b, i, m) != pali[i]) return false;
        }
        c.m = m; c.size = sz; c.shape = -1;
        if (needShape) {
            c.shape = shapeId(b.cells(m));
            if (!s.bank.empty() && find(s.bank.begin(), s.bank.end(), c.shape) == s.bank.end()) return false;
            t = m;
            while (t) { int i = low(t); t &= t - 1; if (poly[i] >= 0 && poly[i] != c.shape) return false; }
        }
        c.adj = b.dilate(m);
        return true;
    }
    Mask reach(Mask m) const { Mask o = 0; for (; m; m &= m - 1) o |= b.nbm[low(m)]; return o; }
    void grow(Mask m, Mask frontier, Mask banned, int size) {
        if (overflow) return;
        Cand c;
        if (accept(m, c)) { cands.push_back(c); if (cands.size() > cap) { overflow = true; return; } }
        if (++steps > stepCap) { overflow = true; return; }
        if (size >= hi) return;
        while (frontier) {
            int i = low(frontier); Mask bit = tied[i]; frontier &= ~bit;
            bool free = !(bit & banned);
            banned |= bit;
            if (!free) continue;
            Mask m2 = m | bit;
            if (growable(m2)) grow(m2, (frontier | reach(bit)) & ~banned & ~m2, banned, pop(m2));
        }
    }
    // Loopy: a single line that starts on the frame can hold no lead, so its two cells stay together.
    vector<Mask> tied;
    void tie() {
        tied.clear();
        for (int i = 0; i < b.n; i++) tied.push_back(Mask(1) << i);
        if (s.loopy) for (bool more = true; more;) {
            more = false;
            for (auto &p : b.points) if (p.lines.size() == 1 && p.frame % 2 == 0) {
                Mask both = tied[p.lines[0][0]] | tied[p.lines[0][1]];
                for (int i = 0; i < b.n; i++) if ((tied[i] & both) && (tied[i] | both) != tied[i]) tied[i] |= both, more = true;
            }
        }
    }
    long steps = 0, stepCap = 6000000;
    // Looks for a second answer inside "within" while the rest of the board stays as it is.
    Mask within = 0; vector<Cand> rest;
    bool other() {
        Mask banned = b.full() & ~within;
        tie();
        cands.clear(); steps = 0; stepCap = 60000;
        needShape = true;
        for (int i = 0; i < b.n; i++) if (within >> i & 1) {
            Mask bit = tied[i];
            if (bit & banned) continue;
            banned |= bit;
            if (growable(bit)) grow(bit, reach(bit) & ~banned, banned, pop(bit));
        }
        if (overflow) return false;
        vector<Cand> live, old;
        for (auto &k : rest) { Cand c; if (!accept(k.m, c)) return false; old.push_back(c); }
        for (auto &c : cands) { bool ok = true; for (auto &r : old) if (!pairOk(r, c)) { ok = false; break; } if (ok) live.push_back(c); }
        found = 0; want = 2; nodes = 0; nodeCap = 20000; aborted = false;
        owner.assign(b.n, -1); chosen.clear();
        for (size_t k = 0; k < old.size(); k++) { Mask q = old[k].m; while (q) { owner[low(q)] = k + 500; q &= q - 1; } }
        rec(live, within);
        return found > 1;
    }
    void enumerate() {
        tie();
        cands.clear(); overflow = false; steps = 0;
        if (s.boxy) {
            for (int y = 0; y < b.h; y++) for (int x = 0; x < b.w; x++)
                for (int hh = 1; y + hh <= b.h; hh++) for (int ww = 1; x + ww <= b.w; ww++) {
                    if (ww * hh > hi) break;
                    Mask m = 0; bool ok = true;
                    for (int j = y; j < y + hh && ok; j++) for (int i = x; i < x + ww; i++) { int k = b.get(i, j); if (k < 0) { ok = false; break; } m |= Mask(1) << k; }
                    if (!ok) break;
                    Cand c;
                    if (growable(m) && accept(m, c)) cands.push_back(c);
                }
            return;
        }
        Mask banned = 0;
        for (int i = 0; i < b.n; i++) {
            Mask bit = tied[i];
            if (bit & banned) continue;
            banned |= bit;
            if (growable(bit)) grow(bit, reach(bit) & ~banned, banned, pop(bit));
        }
    }
    void refilter(const vector<Cand> &base) {
        cands.clear(); overflow = false;
        for (auto &k : base) { Cand c; if (growable(k.m) && accept(k.m, c)) cands.push_back(c); }
    }
    bool pairOk(const Cand &p, const Cand &c) const {
        if (p.m & c.m) return false;
        if (s.match && p.shape != c.shape) return false;
        if (s.mismatch && p.shape == c.shape) return false;
        if (s.sizesep && p.size == c.size && (p.adj & c.m)) return false;
        if (s.mingle && p.shape == c.shape && (p.adj & c.m)) return false;
        for (auto &k : edgeClues) {
            const Cand *A, *B;
            if ((p.m >> k.a & 1) && (c.m >> k.b & 1)) A = &p, B = &c;
            else if ((p.m >> k.b & 1) && (c.m >> k.a & 1)) A = &c, B = &p;
            else continue;
            if (k.type == GEM && A->shape != B->shape) return false;
            if (k.type == DELTA && A->shape == B->shape) return false;
            if (k.type == INEQ && A->size <= B->size) return false;     // clue is stored larger side first
            if (k.type == DIFF && abs(A->size - B->size) != k.n) return false;
        }
        return true;
    }
    bool cornersOk(const vector<int> &owner) const {
        for (auto &k : watch) {
            int o[4], c = 0, blanks = 0;
            for (int j = 0; j < 4; j++) {
                o[j] = owner[b.verts[k.a][j]];
                if (o[j] < 0) { blanks++; continue; }
                bool dup = false; for (int i = 0; i < j; i++) if (o[i] == o[j]) dup = true;
                if (!dup) c++;
            }
            if (c > k.n || c + blanks < k.n) return false;
        }
        if (s.bricky || s.loopy) for (auto &p : b.points) if (!pointOk(p, [&](int i) { return owner[i]; })) return false;
        return true;
    }
    // search
    long nodes = 0, nodeCap = 200000;
    int found = 0, want = 2;
    bool aborted = false, shuffleOrder = false;
    vector<int> owner; vector<Cand> chosen, solution, second;
    void rec(const vector<Cand> &live, Mask left) {
        if (found >= want || aborted) return;
        if (++nodes > nodeCap) { aborted = true; return; }
        if (!left) { found++; if (found == 1) solution = chosen; else if (found == 2) second = chosen; return; }
        vector<int> cnt(b.n, 0);
        for (auto &c : live) { Mask t = c.m; while (t) { cnt[low(t)]++; t &= t - 1; } }
        int best = -1; Mask t = left;
        while (t) { int i = low(t); t &= t - 1; if (best < 0 || cnt[i] < cnt[best]) best = i; }
        if (!cnt[best]) return;
        vector<Cand> opts;
        for (auto &c : live) if (c.m >> best & 1) opts.push_back(c);
        if (shuffleOrder) {
            map<int, int> bySize; for (auto &c : opts) bySize[c.size]++;
            vector<pair<double, int>> key;
            for (size_t i = 0; i < opts.size(); i++) key.push_back({-log((rng() % 1000000 + 1) / 1000001.0) * bySize[opts[i].size], (int)i});
            sort(key.begin(), key.end());
            vector<Cand> o2; for (auto &k : key) o2.push_back(opts[k.second]);
            opts.swap(o2);
        }
        for (auto &c : opts) {
            int id = chosen.size(); Mask q = c.m;
            while (q) { owner[low(q)] = id; q &= q - 1; }
            if (cornersOk(owner)) {
                vector<Cand> nx; nx.reserve(live.size() / 2);
                for (auto &k : live) if (pairOk(c, k)) nx.push_back(k);
                chosen.push_back(c); rec(nx, left & ~c.m); chosen.pop_back();
            }
            q = c.m; while (q) { owner[low(q)] = -1; q &= q - 1; }
            if (found >= want || aborted) return;
        }
    }
    int count(int limit, long capNodes) {
        found = 0; want = limit; nodes = 0; nodeCap = capNodes; aborted = false;
        owner.assign(b.n, -1); chosen.clear();
        rec(cands, b.full());
        return aborted ? -1 : found;
    }
    // deduction grader
    // Tier 1: a cell with one possible piece; cells that always share a piece.
    // Tier 2: a piece whose placement leaves some cell uncoverable is discarded.
    // Returns the tier needed, or 9 when a deeper case split would be required.
    int grade(int maxTier, double &score) {
        vector<Cand> live = cands; Mask left = b.full();
        owner.assign(b.n, -1);
        int tier = 1, placed = 0; double work = 0;
        while (left) {
            bool moved = false;
            vector<int> cnt(b.n, 0); vector<Mask> both(b.n, ~Mask(0));
            for (auto &c : live) { Mask t = c.m; while (t) { int i = low(t); t &= t - 1; cnt[i]++; both[i] &= c.m; } }
            Mask t = left;
            while (t) { int i = low(t); t &= t - 1; if (!cnt[i]) return 9; }
            t = left;
            while (t) {
                int i = low(t); t &= t - 1;
                if (cnt[i] != 1) continue;
                Cand c{}; for (auto &k : live) if (k.m >> i & 1) c = k;
                Mask q = c.m; while (q) { owner[low(q)] = placed; q &= q - 1; }
                placed++; left &= ~c.m;
                vector<Cand> nx; for (auto &k : live) if (pairOk(c, k)) nx.push_back(k);
                live.swap(nx); moved = true; work += 0.3; break;
            }
            if (moved) { if (!cornersOk(owner)) return 9; continue; }
            size_t before = live.size();
            vector<Cand> nx;
            for (auto &k : live) {
                bool ok = true; Mask q = k.m;
                while (q) { int i = low(q); q &= q - 1; if (both[i] & ~k.m) { ok = false; break; } }
                // A cell outside k that always travels with a cell inside k rules k out.
                if (ok) { Mask r = k.adj & left; while (r) { int i = low(r); r &= r - 1; if (both[i] & k.m) { ok = false; break; } } }
                if (ok) nx.push_back(k);
            }
            if (nx.size() < before) { live.swap(nx); work += 0.6; continue; }
            if (maxTier < 2 || live.size() > 4000) return 9;
            tier = 2; nx.clear();
            for (auto &c : live) {
                Mask cover = c.m, q = c.m;
                while (q) { owner[low(q)] = 1000; q &= q - 1; }
                bool ok = cornersOk(owner);
                q = c.m; while (q) { owner[low(q)] = -1; q &= q - 1; }
                if (ok) { for (auto &k : live) if ((k.m & ~cover) && pairOk(c, k)) cover |= k.m; ok = (left & ~cover) == 0; }
                if (ok) nx.push_back(c);
            }
            if (nx.size() == before) return 9;
            work += 1.5 + 1.5 * log2(1.0 + before) / 8; live.swap(nx);
        }
        score = work + log2(1.0 + cands.size()) * 0.5 + b.n * 0.06;
        return tier;
    }
    // How a person gets through: small certain steps first, and only then a piece with several options.
    struct Walk { bool done = false; int first = 0, wide = 0, looks = 0, ifs = 0, widest = 0, easy = 0, leap = 0; double load = 0; };
    Walk walk() const {
        Walk w;
        vector<Cand> live = cands;
        vector<Mask> with(b.n), apart(b.n, 0);
        for (int i = 0; i < b.n; i++) with[i] = Mask(1) << i;
        auto join = [&](int i, int j) {
            if (with[i] >> j & 1) return false;
            Mask m = with[i] | with[j], x = apart[i] | apart[j];
            for (Mask t = m; t; t &= t - 1) with[low(t)] = m, apart[low(t)] = x;
            for (Mask t = x; t; t &= t - 1) apart[low(t)] |= m;
            live.erase(remove_if(live.begin(), live.end(), [&](const Cand &c) { return (c.m & m) && (m & ~c.m); }), live.end());
            return true;
        };
        auto part = [&](int i, int j) {
            if (apart[i] >> j & 1) return false;
            Mask p = with[i], q = with[j];
            for (Mask t = p; t; t &= t - 1) apart[low(t)] |= q;
            for (Mask t = q; t; t &= t - 1) apart[low(t)] |= p;
            live.erase(remove_if(live.begin(), live.end(), [&](const Cand &c) { return (c.m & p) && (c.m & q); }), live.end());
            return true;
        };
        // 1 joined, 0 lead between, -1 open
        auto known = [&](int i, int j) { return with[i] >> j & 1 ? 1 : apart[i] >> j & 1 ? 0 : -1; };
        auto settle = [&](const vector<array<int, 2>> &lines, auto fine) {
            int n = lines.size(), all = -1, any = 0; bool some = false;
            for (int k = 0; k < 1 << n; k++) {
                bool ok = true;
                for (int e = 0; e < n && ok; e++) { int v = known(lines[e][0], lines[e][1]); ok = v < 0 || v == (k >> e & 1); }
                if (ok && fine(k)) all &= k, any |= k, some = true;
            }
            bool moved = false;
            if (some) for (int e = 0; e < n; e++) {
                if (all >> e & 1) moved |= join(lines[e][0], lines[e][1]);
                else if (!(any >> e & 1)) moved |= part(lines[e][0], lines[e][1]);
            }
            return moved;
        };
        auto small = [&]() {
            for (auto &k : edgeClues) if (part(k.a, k.b)) return true;
            for (int i = 0; i < b.n; i++) if (low(with[i]) == i) {
                Mask g = with[i], out = b.dilate(g) & ~apart[i];
                for (Mask t = out; t; t &= t - 1) {
                    int j = low(t); Mask u = g | with[j];
                    if (pop(u) > hi || !growable(u)) return part(i, j);
                }
                if (!out) continue;
                int full = 0, need = 999, most = 0; Mask both = ~Mask(0);
                for (auto &c : live) if (c.m >> i & 1) { full += c.m == g; need = min(need, c.size); most = max(most, c.size); both &= c.m; }
                if (most == pop(g)) return part(i, low(out));
                if (full) continue;
                if (pop(out) == 1) return join(i, low(out));
                // Without this neighbour there would be too little room.
                for (Mask t = out; t; t &= t - 1) {
                    int j = low(t);
                    if (!(both >> j & 1)) continue;
                    Mask seen = g, edge = out & ~with[j];
                    while (edge) { seen |= edge; edge = b.dilate(seen) & ~apart[i] & ~with[j]; }
                    if (pop(seen) < need) return join(i, j);
                }
            }
            for (int i = 0; i < b.n; i++) if (pali[i] >= 0) {
                vector<array<int, 2>> lines; int frame = 4;
                for (int j : b.nb[i]) if (j >= 0) lines.push_back({i, j}), frame--;
                (void)frame;
                if (settle(lines, [&](int k) { Mask r = 0; for (size_t e = 0; e < lines.size(); e++) if (k >> e & 1) r |= Mask(1) << lines[e][1]; return sidePattern(b, i, r) == pali[i]; })) return true;
            }
            for (auto &k : watch) {
                auto &v = b.verts[k.a]; vector<array<int, 2>> lines = {{v[0], v[1]}, {v[0], v[2]}, {v[1], v[3]}, {v[2], v[3]}, {v[0], v[3]}, {v[1], v[2]}};
                const int at[6][2] = {{0, 1}, {0, 2}, {1, 3}, {2, 3}, {0, 3}, {1, 2}};
                if (settle(lines, [&](int s) {
                    int o[4] = {0, 1, 2, 3};
                    for (int go = 0; go < 3; go++) for (int e = 0; e < 6; e++) if (s >> e & 1) o[at[e][0]] = o[at[e][1]] = min(o[at[e][0]], o[at[e][1]]);
                    for (int e = 0; e < 6; e++) if (!(s >> e & 1) && o[at[e][0]] == o[at[e][1]]) return false;
                    return (int)set<int>(o, o + 4).size() == k.n;
                })) return true;
            }
            if (s.bricky || s.loopy) for (auto &p : b.points)
                if (settle(p.lines, [&](int k) { int lead = p.frame + p.lines.size() - __builtin_popcount(k); return !(p.frame == 0 && lead == 1) && !(s.bricky && lead == 4) && !(s.loopy && lead % 2); })) return true;
            return false;
        };
        auto open = [&]() { int c = 0; for (auto &e : b.edges) c += known(e[0], e[1]) < 0; return c; };
        for (int turn = 0; turn < 4000; turn++) {
            int was = open(), run = 0;
            while (small()) run++;
            w.easy += run;
            w.leap = max(w.leap, was - open());
            if (!open()) { w.done = true; break; }
            vector<int> cnt(b.n, 0); vector<Mask> both(b.n, ~Mask(0)), any(b.n, 0);
            for (auto &c : live) for (Mask t = c.m; t; t &= t - 1) { int i = low(t); cnt[i]++; both[i] &= c.m; any[i] |= c.m; }
            int best = -1;
            for (int i = 0; i < b.n; i++) {
                if (!cnt[i]) { w.done = false; w.first = -9; return w; }
                bool news = (both[i] & ~with[i]) || (b.dilate(both[i]) & ~any[i] & ~apart[i]);
                if (news && (best < 0 || cnt[i] < cnt[best])) best = i;
            }
            int cost = 0;
            // A guess ahead: this option would leave some cell without a piece.
            vector<int> order;
            for (int i = 0; i < b.n; i++) if (low(with[i]) == i && cnt[i] > 1 && cnt[i] <= 40 && (best < 0 || cnt[i] < cnt[best])) order.push_back(i);
            sort(order.begin(), order.end(), [&](int i, int j) { return cnt[i] < cnt[j]; });
            vector<Mask> gone;
            // Plain to see: it leaves a pocket too small for any piece, or nothing fits across a clue.
            bool plain = false;
            auto clash = [&](const Cand &c) {
                for (Mask left = b.full() & ~c.m, near = c.adj; near;) {
                    Mask m = near & -near;
                    for (bool more = true; more;) { Mask o = 0; for (Mask t = m; t; t &= t - 1) o |= b.nbm[low(t)] & ~apart[low(t)] & left & ~m; more = o; m |= o; }
                    int need = lo; for (Mask t = m; t; t &= t - 1) if (area[low(t)]) need = max(need, area[low(t)]);
                    if (pop(m) < need) return true;
                    near &= ~m;
                }
                for (auto &k : edgeClues) if (((c.m >> k.a) ^ (c.m >> k.b)) & 1) {
                    int j = c.m >> k.a & 1 ? k.b : k.a; bool fits = false;
                    for (auto &d : live) if ((d.m >> j & 1) && pairOk(c, d)) { fits = true; break; }
                    if (!fits) return true;
                }
                // Lead round the option, as the corners and the sides of its neighbours see it.
                auto now = [&](int i, int j) { bool p = c.m >> i & 1, q = c.m >> j & 1; return p && q ? 1 : p != q ? 0 : known(i, j); };
                for (auto &k : watch) {
                    auto &v = b.verts[k.a]; bool fits = false; int in = 0;
                    for (int i : v) in += c.m >> i & 1;
                    if (!in) continue;
                    for (int code = 0; code < 256 && !fits; code++) {
                        int o[4] = {code & 3, code >> 2 & 3, code >> 4 & 3, code >> 6 & 3}; bool ok = (int)set<int>(o, o + 4).size() == k.n;
                        for (int i = 0; i < 4 && ok; i++) for (int j = 0; j < i; j++) { int z = now(v[i], v[j]); if (z >= 0 && z != (o[i] == o[j])) { ok = false; break; } }
                        fits = ok;
                    }
                    if (!fits) return true;
                }
                if (s.bricky || s.loopy) for (auto &p : b.points) if ((p.cells & c.m) && (p.cells & ~c.m)) {
                    int lead = p.frame, blank = 0;
                    for (auto &e : p.lines) { int z = now(e[0], e[1]); lead += z == 0; blank += z < 0; }
                    if (!blank && ((s.bricky && lead == 4) || (s.loopy && lead % 2))) return true;
                }
                for (Mask t = c.adj; t; t &= t - 1) {
                    int i = low(t), shut = 0, wide = 0; if (pali[i] < 0) continue;
                    for (int d = 0; d < 4; d++) { int j = b.nb[i][d], z = j < 0 ? 0 : now(i, j); if (z == 0) shut |= 1 << d; else if (z < 0) wide |= 1 << d; }
                    bool fits = false;
                    for (int more = wide;; more = (more - 1) & wide) {
                        int o = shut | more, n = __builtin_popcount(o), say = n == 2 ? (o == 5 || o == 10 ? 3 : 2) : n < 2 ? n : n + 1;
                        if (say == pali[i]) { fits = true; break; }
                        if (!more) break;
                    }
                    if (!fits) return true;
                }
                return false;
            };
            if (s.match) {  // one shape for the whole pane: some cell shows that this one fails
                map<int, Mask> cover; for (auto &c : live) cover[c.shape] |= c.m;
                set<int> out; for (auto &k : cover) if (k.second != b.full()) out.insert(k.first);
                if (!out.empty()) {
                    live.erase(remove_if(live.begin(), live.end(), [&](const Cand &c) { return out.count(c.shape); }), live.end());
                    w.looks++; w.load += log2(1.0 + out.size()); w.wide = max(w.wide, (int)min<size_t>(out.size(), 12)); if (!w.first) w.first = 1;
                    continue;
                }
            }
            for (int i : order) {
                for (auto &c : live) if ((c.m >> i & 1) && clash(c)) gone.push_back(c.m);
                if (!gone.empty()) { cost = cnt[i]; plain = true; break; }
            }
            if (!plain) for (int i : order) {
                if (cnt[i] > 24 || (best >= 0 && cnt[i] * 4 >= cnt[best])) break;
                for (auto &c : live) if (c.m >> i & 1) {
                    Mask cover = c.m;
                    for (auto &k : live) if ((k.m & ~cover) && pairOk(c, k)) cover |= k.m;
                    if (b.full() & ~cover) gone.push_back(c.m);
                }
                if (!gone.empty()) { cost = cnt[i]; break; }
            }
            if (!gone.empty()) {
                live.erase(remove_if(live.begin(), live.end(), [&](const Cand &c) { return find(gone.begin(), gone.end(), c.m) != gone.end(); }), live.end());
                int felt = plain ? cost : cost * 4;
                (plain ? w.looks : w.ifs)++; w.load += (plain ? 0 : 1) + log2(1.0 + cost); w.wide = max(w.wide, felt); if (!w.first) w.first = felt;
                continue;
            }
            if (best < 0) return w;
            cost = cnt[best];
            Mask b2 = both[best], a2 = any[best], x2 = b.dilate(b2) & ~a2;
            for (Mask t = b2; t; t &= t - 1) join(best, low(t));
            for (Mask t = x2; t; t &= t - 1) part(best, low(t));
            // Finished pieces rule out others: the same shape, or the same size next door.
            vector<Cand> set;
            for (auto &c : live) if (with[low(c.m)] == c.m && !(c.adj & ~apart[low(c.m)])) set.push_back(c);
            for (auto &p : set) live.erase(remove_if(live.begin(), live.end(), [&](const Cand &c) { return c.m != p.m && !pairOk(p, c); }), live.end());
            w.looks++; w.load += log2(1.0 + cost); w.wide = max(w.wide, cost); w.widest = max(w.widest, cost); if (!w.first) w.first = cost;
        }
        return w;
    }
};

static vector<string> makeMask(const Spec &s) {
    if (!s.mask.empty()) return s.mask;
    for (int go = 0; go < 5000; go++) {
        vector<string> m(s.h, string(s.w, '.'));
        int k = s.holes, guard = 0;
        while (k > 0 && guard++ < 200) {
            int x = rnd(s.w), y = rnd(s.h);
            if (m[y][x] == '#') continue;
            set<pair<int, int>> all = {{x, y}};
            if (s.symmetric) {
                int u = s.w - 1 - x, v = s.h - 1 - y;
                if (s.mirror == 'x') all.insert({u, y});
                else all.insert({u, v});
                if (s.mirror == 'q') all.insert({u, y}), all.insert({x, v});
            }
            if ((int)all.size() > k) continue;
            // Prefer edges: holes read as the silhouette of the window.
            if (x > 0 && y > 0 && x < s.w - 1 && y < s.h - 1 && rnd(4)) continue;
            for (auto &q : all) m[q.second][q.first] = '#';
            k -= all.size();
        }
        Board b; b.build(s.w, s.h, m);
        if (k == 0 && b.connected(b.full())) return m;
    }
    fprintf(stderr, "%s: no such holes\n", s.id.c_str());
    exit(2);
}

// Whether a clue is true of a finished board.
static bool holds(const Board &b, const vector<Cand> &sol, const Clue &k) {
    auto at = [&](int i) -> const Cand & { for (auto &c : sol) if (c.m >> i & 1) return c; return sol[0]; };
    if (k.type == WATCH) { set<const Cand *> o; for (int j : b.verts[k.a]) o.insert(&at(j)); return (int)o.size() == k.n; }
    const Cand &A = at(k.a);
    if (k.type == AREA) return A.size == k.n;
    if (k.type == POLY) return shapeId(b.cells(A.m)) == k.n;
    if (k.type == PALI) return sidePattern(b, k.a, A.m) == k.n;
    if (k.type == COMPASS) {
        for (int d = 0; d < 4; d++) if (compassAt(k.n, d) != 255 && pop(A.m & b.side[k.a][d]) != compassAt(k.n, d)) return false;
        return true;
    }
    const Cand &B = at(k.b);
    if (&A == &B) return false;
    int p = shapeId(b.cells(A.m)), q = shapeId(b.cells(B.m));
    return k.type == GEM ? p == q : k.type == DELTA ? p != q : k.type == INEQ ? A.size > B.size : abs(A.size - B.size) == k.n;
}

// How alike the pieces of an answer are, and how uneven the clues lie. 0 is best.
static double dullness(const Spec &s, const Board &b, const vector<Cand> &sol, const vector<Clue> &all) {
    int n = sol.size(), single = 0, bars = 0, twins = 0;
    map<int, int> same, sizes;
    for (auto &c : sol) {
        single += c.size == 1; same[c.shape]++; sizes[c.size]++;
        int x0 = 99, y0 = 99, x1 = 0, y1 = 0;
        for (auto &p : b.cells(c.m)) x0 = min(x0, p.first), x1 = max(x1, p.first), y0 = min(y0, p.second), y1 = max(y1, p.second);
        bars += c.size > 2 && (x0 == x1 || y0 == y1);
    }
    for (int i = 0; i < n; i++) for (int j = 0; j < i; j++) twins += sol[i].shape == sol[j].shape && (sol[i].adj & sol[j].m);
    double out = s.loopy ? 0.8 * max(0, 3 - n) + 0.4 * max(0, b.n / 9 - n) : 0;
    out += 4.0 * max(0.0, double(single) / n - 0.12);
    if (!s.match && s.bank.empty()) {
        double kinds = double(same.size()) / n, fair = s.boxy || s.precision == 3 ? 0.35 : 0.6;
        out += 3.0 * max(0.0, fair - kinds) + 2.0 * max(0.0, double(bars) / n - 0.3) + (s.precision ? 0 : 1.5 * max(0.0, double(twins) / n - 0.35));
        if (!s.precision) for (auto &z : sizes) out += 2.0 * max(0.0, double(z.second) / n - 0.5);
    } else if (!s.bank.empty()) for (int k : s.bank) out += same.count(k) ? 0 : 1.5;
    if (s.even) {
        set<array<int, 2>> at; int odd = 0, seen = 0;
        for (auto &k : all) if (k.type != WATCH && (k.type < GEM || k.type > DIFF)) at.insert({b.cx[k.a], b.cy[k.a]});
        for (auto &p : at) seen++, odd += !at.count({b.w - 1 - p[0], p[1]}) && !at.count({b.w - 1 - p[0], b.h - 1 - p[1]});
        if (seen) out += 1.2 * odd / seen;
    }
    return out;
}

// True when some rule of the pane can be left out and the answer stays the only one.
static bool idleRule(const Spec &s, const Board &b, const vector<Clue> &all, const vector<Cand> &sol) {
    vector<Spec> less;
    auto drop = [&](bool on, auto change) { if (on) { Spec t = s; change(t); less.push_back(t); } };
    drop(s.precision, [](Spec &t) { t.precision = 0; });
    drop(s.rhi, [](Spec &t) { t.rlo = t.rhi = 0; });
    drop(s.minimum, [](Spec &t) { t.minimum = 0; });
    drop(s.maximum, [](Spec &t) { t.maximum = 0; });
    drop(s.boxy, [](Spec &t) { t.boxy = false; });
    drop(s.nonboxy, [](Spec &t) { t.nonboxy = false; });
    drop(!s.bank.empty(), [](Spec &t) { t.bank.clear(); });
    drop(s.solitude >= 0, [](Spec &t) { t.solitude = -1; });
    drop(s.match, [](Spec &t) { t.match = false; });
    drop(s.mismatch, [](Spec &t) { t.mismatch = false; });
    drop(s.mingle, [](Spec &t) { t.mingle = false; });
    drop(s.sizesep, [](Spec &t) { t.sizesep = false; });
    drop(s.bricky, [](Spec &t) { t.bricky = false; });
    drop(s.loopy, [](Spec &t) { t.loopy = false; });
    for (auto &t : less) {
        // Two neighbours cut another way, or joined, are the quickest second answer.
        bool second = false;
        for (size_t i = 0; i < sol.size() && !second; i++) for (size_t j = 0; j < i && !second; j++) if (sol[i].adj & sol[j].m) {
            if (sol[i].size + sol[j].size > 18) continue;
            Problem p(t, b, all, false);
            p.within = sol[i].m | sol[j].m;
            for (size_t k = 0; k < sol.size(); k++) if (k != i && k != j) p.rest.push_back(sol[k]);
            second = p.other();
        }
        if (second) continue;
        Problem p(t, b, all, false);
        p.stepCap = 600000; p.enumerate();
        if (!p.overflow && p.count(2, 100000) == 1) return true;
    }
    return false;
}

// Lead that never ends or forks parts the board into two colours, with one colour along the frame.
static vector<Cand> loops(Problem &g) {
    const Board &b = g.b;
    vector<int> rim(b.n, 0), dark(b.n, 0);
    for (auto &p : b.points) if (p.frame) for (int i = 0; i < b.n; i++) if (p.cells >> i & 1) rim[i] = 1;
    for (int i = 0; i < b.n; i++) dark[i] = !rim[i] && rnd(100) < 45;
    for (int k = 0; k < b.n / 2; k++) {
        int i = rnd(b.n), c = 0, d = 0;
        for (int j : b.nb[i]) if (j >= 0) c++, d += dark[j];
        if (!rim[i] && c) dark[i] = d * 2 > c ? 1 : d * 2 < c ? 0 : dark[i];
        if (!rim[i] && rnd(4) == 0) dark[i] ^= 1;
    }
    vector<Cand> out; Mask left = b.full();
    while (left) {
        Mask m = Mask(1) << low(left), f = m;
        while (f) { int i = low(f); f &= f - 1; for (int j : b.nb[i]) if (j >= 0 && dark[j] == dark[i] && !(m >> j & 1)) m |= Mask(1) << j, f |= Mask(1) << j; }
        Cand c{};
        if (!g.growable(m) || !g.accept(m, c)) return {};
        for (auto &k : out) if (!g.pairOk(k, c)) return {};
        out.push_back(c); left &= ~m;
    }
    return out;
}

static string toJson(const Spec &s, const Board &b, const vector<string> &mask, const vector<Cand> &sol, const vector<int> &own, const vector<Clue> &all, int tr, double sc) {
    ostringstream o;
    o << "{\"id\":\"" << s.id << "\",\"island\":\"" << s.island << "\",\"hidden\":" << (s.hidden ? "true" : "false")
      << (s.name.empty() ? "" : ",\"name\":\"" + s.name + "\"") << ",\"tier\":" << tr << ",\"score\":" << round(sc * 10) / 10 << ",\"rows\":[";
    for (int y = 0; y < b.h; y++) o << (y ? "," : "") << "\"" << mask[y] << "\"";
    o << "],\"rules\":["; bool first = true;
    auto rule = [&](const string &t) { o << (first ? "" : ",") << t; first = false; };
    auto list = [&](const vector<int> &v) { string r; for (size_t i = 0; i < v.size(); i++) r += string(i ? "," : "") + "\"" + shapeStr(shapes[v[i]]) + "\""; return r; };
    if (s.precision) rule("{\"t\":\"precision\",\"n\":" + to_string(s.precision) + "}");
    if (s.rhi) rule("{\"t\":\"range\",\"lo\":" + to_string(s.rlo) + ",\"hi\":" + to_string(s.rhi) + "}");
    if (s.minimum) rule("{\"t\":\"minimum\",\"n\":" + to_string(s.minimum) + "}");
    if (s.maximum) rule("{\"t\":\"maximum\",\"n\":" + to_string(s.maximum) + "}");
    if (s.boxy) rule("{\"t\":\"boxy\"}");
    if (s.nonboxy) rule("{\"t\":\"nonboxy\"}");
    if (!s.bank.empty()) rule("{\"t\":\"bank\",\"shapes\":[" + list(s.bank) + "]}");
    if (s.rose) rule("{\"t\":\"rose\"}");
    if (s.solitude >= 0) rule("{\"t\":\"solitude\"}");
    if (s.match) rule("{\"t\":\"match\"}");
    if (s.mismatch) rule("{\"t\":\"mismatch\"}");
    if (s.mingle) rule("{\"t\":\"mingle\"}");
    if (s.sizesep) rule("{\"t\":\"sizesep\"}");
    if (s.bricky) rule("{\"t\":\"bricky\"}");
    if (s.loopy) rule("{\"t\":\"loopy\"}");
    o << "],\"clues\":["; first = true;
    for (auto &k : all) {
        string t = string("{\"t\":\"") + TN[k.type] + "\"";
        if (k.type == WATCH) t += ",\"x\":" + to_string(b.vpos[k.a][0]) + ",\"y\":" + to_string(b.vpos[k.a][1]) + ",\"n\":" + to_string(k.n);
        else if (k.type <= PALI || k.type == ROSE || k.type == COMPASS) {
            t += ",\"x\":" + to_string(b.cx[k.a]) + ",\"y\":" + to_string(b.cy[k.a]);
            if (k.type == COMPASS) {
                t += ",\"reach\":[";
                for (int d = 0; d < 4; d++) t += (d ? "," : "") + to_string(compassAt(k.n, d) == 255 ? -1 : compassAt(k.n, d));
                rule(t + "]}");
                continue;
            }
            t += k.type == POLY ? ",\"shape\":\"" + shapeStr(shapes[k.n]) + "\"" : ",\"n\":" + to_string(k.n);
        } else {
            int p = min(k.a, k.b), q = max(k.a, k.b), d = b.cx[p] == b.cx[q] ? 1 : 0;
            t += ",\"x\":" + to_string(b.cx[p]) + ",\"y\":" + to_string(b.cy[p]) + ",\"d\":" + to_string(d);
            if (k.type == INEQ) t += ",\"n\":" + to_string(k.a == p ? 1 : -1);  // 1: right/lower side is smaller
            if (k.type == DIFF) t += ",\"n\":" + to_string(k.n);
        }
        rule(t + "}");
    }
    o << "],\"solution\":[";
    for (int y = 0; y < b.h; y++) { o << (y ? ",\"" : "\""); for (int x = 0; x < b.w; x++) { int i = b.get(x, y); o << (i < 0 ? '#' : (char)(own[i] < 26 ? 'a' + own[i] : 'A' + own[i] - 26)); } o << "\""; }
    o << "]}";
    return o.str();
}

// Panes with an idea: the answer repeats when the board is turned or mirrored, and so do the clues.
// Prints the best few, one to a line, for a person to choose from.
static int compose(const Spec &s, double limit) {
    double t0 = now();
    vector<string> mask = makeMask(s);
    Board b; b.build(s.w, s.h, mask);
    // Where each cell goes, and where right, down, left and up go: for the answer, then for the clues.
    vector<vector<int>> turns, lays, facing;
    auto add = [&](auto f) {
        vector<int> p, way;
        const int dx[] = {1, 0, -1, 0}, dy[] = {0, 1, 0, -1};
        auto from = f(9, 9);
        for (int d = 0; d < 4; d++) { auto to = f(9 + dx[d], 9 + dy[d]); for (int e = 0; e < 4; e++) if (to.first - from.first == dx[e] && to.second - from.second == dy[e]) way.push_back(e); }
        facing.push_back(way);
        for (int i = 0; i < b.n; i++) { auto q = f(b.cx[i], b.cy[i]); p.push_back(b.get(q.first, q.second)); }
        if (find(p.begin(), p.end(), -1) != p.end()) { fprintf(stderr, "%s: outline does not repeat\n", s.id.c_str()); exit(2); }
        turns.push_back(p);
    };
    int W = s.w - 1, H = s.h - 1;
    auto repeat = [&](const string &how) {
        turns.clear(); facing.clear();
        add([](int x, int y) { return make_pair(x, y); });
        if (how == "turn") { add([&](int x, int y) { return make_pair(H - y, x); }); add([&](int x, int y) { return make_pair(y, W - x); }); }
        if (how == "turn" || how == "half" || how == "four") add([&](int x, int y) { return make_pair(W - x, H - y); });
        if (how == "mirror" || how == "four") add([&](int x, int y) { return make_pair(W - x, y); });
        if (how == "flip" || how == "four") add([&](int x, int y) { return make_pair(x, H - y); });
    };
    repeat(s.fold); lays = turns;
    if (!s.lay.empty()) { auto answer = turns; repeat(s.lay); lays = turns; turns = answer; }
    auto image = [&](Mask m, const vector<int> &p) { Mask o = 0; for (; m; m &= m - 1) o |= Mask(1) << p[low(m)]; return o; };

    Problem gen(s, b, {}, true); gen.cap = 300000;
    if (!s.loopy) gen.enumerate();
    if (gen.overflow || (gen.cands.empty() && !s.loopy)) { fprintf(stderr, "%s: too many pieces\n", s.id.c_str()); return 1; }
    vector<vector<int>> by(b.n);
    vector<vector<Mask>> images;
    for (size_t k = 0; k < gen.cands.size(); k++) {
        Mask m = gen.cands[k].m; vector<Mask> all; bool fits = true;
        for (auto &p : turns) { Mask q = image(m, p); if (find(all.begin(), all.end(), q) == all.end()) { for (Mask o : all) fits &= !(o & q); all.push_back(q); } }
        images.push_back(all);
        if (fits) for (int i = 0; i < b.n; i++) if (m >> i & 1) by[i].push_back(k);
    }
    map<string, pair<double, string>> best;
    Spec plain = s; plain.rose = 0; plain.solitude = -1;
    Problem probe(s, b, {}, false);
    bool bounded = probe.hi <= 8 || s.boxy || s.loopy;
    vector<Cand> base;
    if (bounded) { Problem q(plain, b, {}, false); q.enumerate(); base = q.cands; }
    // Lead in loops can be coloured like a chessboard: across every lead, and the frame, the colour changes.
    vector<int> open(s.w * s.h, 0);
    for (bool more = true; more;) {
        more = false;
        for (int y = 0; y < s.h; y++) for (int x = 0; x < s.w; x++) if (b.get(x, y) < 0 && !open[y * s.w + x]) {
            bool out = !x || !y || x == W || y == H;
            for (auto [i, j] : {pair{x + 1, y}, {x - 1, y}, {x, y + 1}, {x, y - 1}}) if (!out && b.get(i, j) < 0 && open[j * s.w + i]) out = true;
            if (out) open[y * s.w + x] = 1, more = true;
        }
    }
    auto loops = [&](vector<Mask> &parts) {
        int hole = rnd(2); vector<int> tone(b.n, -1);
        for (int i = 0; i < b.n; i++) for (auto [x, y] : {pair{b.cx[i] + 1, b.cy[i]}, {b.cx[i] - 1, b.cy[i]}, {b.cx[i], b.cy[i] + 1}, {b.cx[i], b.cy[i] - 1}}) {
            if (b.get(x, y) >= 0) continue;
            int t = x < 0 || y < 0 || x > W || y > H || open[y * s.w + x] ? 1 : 1 - hole;
            if (tone[i] == 1 - t) return false;
            tone[i] = t;
        }
        for (int i = 0; i < b.n; i++) if (tone[i] < 0) { int t = rnd(2); for (auto &p : turns) tone[p[i]] = t; }
        for (Mask left = b.full(); left;) {
            Mask m = left & -left;
            for (bool more = true; more;) { more = false; for (int i = 0; i < b.n; i++) if (m >> i & 1) for (int j : b.nb[i]) if (j >= 0 && !(m >> j & 1) && tone[j] == tone[i]) m |= Mask(1) << j, more = true; }
            parts.push_back(m); left &= ~m;
        }
        return true;
    };
    long made = 0, sound = 0, one = 0; double top = 99;
    while (now() - t0 < limit && !(s.load && top < (b.n < 26 ? 2.4 : 1.4) + 0.25 * (now() - t0))) {
        if (s.load && !one && sound > 150 && now() - t0 > limit * 0.35) break;  // these rules do not get on
        vector<Mask> parts; Mask left = b.full(); int steps = 0;
        function<bool()> fill = [&]() {
            if (!left) return true;
            if (++steps > 3000) return false;
            int at = low(left), few = 1 << 30;
            for (Mask t = left; t; t &= t - 1) { int i = low(t), c = 0; for (int j : b.nb[i]) c += j >= 0 && (left >> j & 1); if (c < few) few = c, at = i; }
            vector<int> order = by[at]; shuffle(order.begin(), order.end(), rng);
            int tried = 0;
            for (int k : order) {
                Mask u = 0; for (Mask q : images[k]) u |= q;
                if (u & ~left) continue;
                if (++tried > 6) break;
                size_t was = parts.size();
                left &= ~u; for (Mask q : images[k]) parts.push_back(q);
                if (fill()) return true;
                left |= u; parts.resize(was);
            }
            return false;
        };
        if (!(s.loopy ? loops(parts) : fill()) || parts.size() < 2) continue;
        made++;
        vector<Cand> sol;
        if (s.loopy) { Cand c; for (Mask m : parts) if (gen.accept(m, c)) sol.push_back(c); if (sol.size() != parts.size()) continue; }
        else for (Mask m : parts) for (auto &c : gen.cands) if (c.m == m) { sol.push_back(c); break; }
        { Problem r(plain, b, {}, false); r.refilter(sol); if (r.cands.size() != sol.size() || r.count(2, 1000) != 1) continue; }
        map<int, int> same; int most = 0, single = 0; for (auto &c : sol) most = max(most, ++same[c.shape]), single += c.size == 1;
        if (most > s.maxSame || single * 5 > (int)sol.size()) continue;
        sound++;
        vector<int> own(b.n);
        for (size_t r = 0; r < sol.size(); r++) for (int i = 0; i < b.n; i++) if (sol[r].m >> i & 1) own[i] = r;

        // One symbol of a kind to a piece, at the same spot in each copy of it.
        auto want = [&](int t) { return s.clue.count(TN[t]) && s.clue.at(TN[t]).second > 0; };
        vector<Clue> fixed; bool fits = true; Mask used = 0;
        auto stamp = [&](int kinds, bool solo) {
            fixed.clear(); used = 0; fits = true;
            for (int k = 0; k < kinds && fits; k++) {
                vector<int> has(sol.size(), 0);
                for (size_t r = 0; r < sol.size() && fits; r++) if (!has[r]) {
                    vector<int> spots;
                    for (int i = 0; i < b.n; i++) if (own[i] == (int)r && !(used >> i & 1)) {
                        bool stays = true;
                        for (auto &p : lays) for (auto &q : lays) if (has[own[p[i]]] || (used >> p[i] & 1) || (own[p[i]] == own[q[i]] && p[i] != q[i])) stays = false;
                        if (stays) spots.push_back(i);
                    }
                    if (spots.empty()) { fits = false; break; }
                    int i = spots[rnd(spots.size())], t = ROSE;
                    vector<int> ts; for (int q : {AREA, POLY, PALI, COMPASS}) if (solo && want(q)) ts.push_back(q);
                    if (!ts.empty() && rnd(100) >= s.solitude) t = ts[rnd(ts.size())];
                    int shown = 1 + rnd(15);
                    for (size_t q = 0; q < lays.size(); q++) if (!has[own[lays[q][i]]]) {
                        int j = lays[q][i], o = own[j]; has[o] = 1; used |= Mask(1) << j;
                        if (t == COMPASS) {
                            int n = 0; for (int d = 0; d < 4; d++) n |= 255 << (8 * d);
                            for (int d = 0; d < 4; d++) if (shown >> d & 1) { int e = facing[q][d]; n = (n & ~(255 << (8 * e))) | pop(sol[o].m & b.side[j][e]) << (8 * e); }
                            fixed.push_back({t, j, 0, n}); continue;
                        }
                        fixed.push_back({t, j, 0, t == AREA ? sol[o].size : t == POLY ? sol[o].shape : t == PALI ? sidePattern(b, j, sol[o].m) : k});
                    }
                }
            }
        };
        for (int go = 0; go < (s.lay.empty() ? 1 : 60); go++) {
            if (s.rose) stamp(s.rose, false); else if (s.solitude >= 0) stamp(1, true);
            if (fits) break;
        }
        if (!fits) continue;

        // Everything true of the answer, in groups that repeat with it.
        vector<vector<Clue>> groups; map<int, int> say;
        auto group = [&](const Clue &k, auto moved) {
            vector<Clue> g;
            for (auto &p : lays) { Clue c = moved(p); if (c.type < 0 || (s.alike && say.count(c.type) && say[c.type] != c.n)) return; if (none_of(g.begin(), g.end(), [&](const Clue &d) { return d.a == c.a && d.b == c.b; })) g.push_back(c); }
            for (auto &c : g) if (make_pair(min(c.a, c.b), max(c.a, c.b)) < make_pair(min(k.a, k.b), max(k.a, k.b))) return;
            groups.push_back(g);
        };
        if (s.alike) {
            if (want(PALI)) { int i = rnd(b.n); say[PALI] = sidePattern(b, i, sol[own[i]].m); if (say[PALI] < 1) continue; }
            if (want(AREA)) say[AREA] = sol[rnd(sol.size())].size;
            if (want(POLY)) say[POLY] = sol[rnd(sol.size())].shape;
            if (want(WATCH)) say[WATCH] = 1 + rnd(4);
            if (want(COMPASS)) {
                int i = rnd(b.n), shown = 1 + rnd(15); vector<int> v;
                for (int d = 0; d < 4; d++) v.push_back(shown >> d & 1 ? pop(sol[own[i]].m & b.side[i][d]) : 255);
                sort(v.begin(), v.end()); say[COMPASS] = 0; for (int x : v) say[COMPASS] = say[COMPASS] * 256 + x;
            }
            if (want(DIFF)) { vector<int> d; for (auto &e : b.edges) if (own[e[0]] != own[e[1]]) d.push_back(abs(sol[own[e[0]]].size - sol[own[e[1]]].size)); say[DIFF] = d[rnd(d.size())]; }
        }
        if (s.solitude < 0) for (int i = 0; i < b.n; i++) if (!(used >> i & 1)) for (int t : {AREA, POLY, PALI}) if (want(t)) {
            auto value = [&](int j) { return t == AREA ? sol[own[j]].size : t == POLY ? sol[own[j]].shape : sidePattern(b, j, sol[own[j]].m); };
            group({t, i, 0, value(i)}, [&](const vector<int> &p) { return Clue{t, p[i], 0, value(p[i])}; });
        }
        auto compassOf = [&](int i, int shown) {
            int n = 0;
            for (int d = 0; d < 4; d++) n |= (shown >> d & 1 ? pop(sol[own[i]].m & b.side[i][d]) : 255) << (8 * d);
            return n;
        };
        // For a compass the places repeat and the directions turn with them.
        auto turned = [&](int shown, int k) { int o = 0; for (int d = 0; d < 4; d++) if (shown >> d & 1) o |= 1 << facing[k][d]; return o; };
        auto counts = [&](int n) { vector<int> v; for (int d = 0; d < 4; d++) v.push_back(compassAt(n, d)); sort(v.begin(), v.end()); int o = 0; for (int x : v) o = o * 256 + x; return o; };
        if (s.solitude < 0 && want(COMPASS)) for (int i = 0; i < b.n; i++) if (!(used >> i & 1)) for (int go = 0; go < 2; go++) {
            int shown = go ? 15 : 1 + rnd(15); bool stays = true;
            for (size_t k = 0; k < lays.size(); k++) if (lays[k][i] == i && turned(shown, k) != shown) stays = false;
            if (!stays) continue;
            if (s.alike && say.count(COMPASS) && counts(compassOf(i, shown)) != say[COMPASS]) continue;
            size_t k = 0; vector<Clue> g; bool first = true;
            for (; k < lays.size(); k++) {
                Clue c{COMPASS, lays[k][i], 0, compassOf(lays[k][i], turned(shown, k))};
                if (s.alike && say.count(COMPASS) && counts(c.n) != say[COMPASS]) first = false;
                if (c.a < i) first = false;
                if (none_of(g.begin(), g.end(), [&](const Clue &d) { return d.a == c.a; })) g.push_back(c);
            }
            if (first) groups.push_back(g);
        }
        if (want(WATCH)) {
            map<vector<int>, int> spot;
            auto key = [&](array<int, 4> v) { vector<int> k(v.begin(), v.end()); sort(k.begin(), k.end()); return k; };
            for (size_t v = 0; v < b.verts.size(); v++) spot[key(b.verts[v])] = v;
            auto meet = [&](int v) { set<int> o; for (int j : b.verts[v]) o.insert(own[j]); return (int)o.size(); };
            for (size_t v = 0; v < b.verts.size(); v++)
                group({WATCH, (int)v, 0, meet(v)}, [&](const vector<int> &p) { array<int, 4> q = b.verts[v]; for (int &j : q) j = p[j]; int u = spot[key(q)]; return Clue{WATCH, u, 0, meet(u)}; });
        }
        for (auto &e : b.edges) if (own[e[0]] != own[e[1]]) {
            auto tell = [&](int t, int x, int y) {
                const Cand &X = sol[own[x]], &Y = sol[own[y]];
                bool ok = own[x] != own[y] && (t == GEM ? X.shape == Y.shape : t == DELTA ? X.shape != Y.shape : t == INEQ ? X.size != Y.size : true);
                if (t == INEQ && X.size < Y.size) swap(x, y);
                if (t != INEQ && x > y) swap(x, y);
                return Clue{ok ? t : -1, x, y, t == DIFF ? abs(X.size - Y.size) : 0};
            };
            for (int t : {GEM, DELTA, DIFF, INEQ}) if (want(t)) {
                Clue k = tell(t, e[0], e[1]);
                if (k.type >= 0 && (t != DIFF || k.n || rnd(3) == 0)) group(k, [&](const vector<int> &p) { return tell(t, p[k.a], p[k.b]); });
            }
        }
        double sc = 0; int tr = 9; bool on_ = false; Problem::Walk path;
        auto flat = [&](const vector<vector<Clue>> &g) { vector<Clue> all = fixed; for (auto &q : g) all.insert(all.end(), q.begin(), q.end()); return all; };
        auto clear = [&](const vector<vector<Clue>> &g) {  // at most one clue to a cell or a line
            set<array<int, 3>> on;
            for (auto &c : flat(g)) if (!on.insert({c.type == WATCH ? 1 : c.type >= GEM && c.type <= DIFF ? 2 : 0, min(c.a, c.type >= GEM && c.type <= DIFF ? c.b : c.a), c.type >= GEM && c.type <= DIFF ? max(c.a, c.b) : 0}).second) return false;
            return true;
        };
        auto solvable = [&](const vector<vector<Clue>> &g) {
            Problem p(s, b, flat(g), false);
            if (bounded) p.refilter(base); else p.enumerate();
            if (p.overflow) return false;
            if (s.load) {
                auto w = p.walk();
                if (!w.done || w.ifs > s.ifs || w.wide > s.wide || (on_ && w.load > s.load * 1.25 + 2)) return false;
                sc = w.load; tr = 2; path = w; return true;
            }
            if (p.count(2, 4000) != 1) return false;
            double z = 0; int q = p.grade(2, z);
            if (q > min(s.tier, 2)) return false;
            sc = z; tr = q; return true;
        };
        // Add groups until one answer is left, then take away what is not needed.
        for (int go = 0; go < 6 && now() - t0 < limit; go++) {
            shuffle(groups.begin(), groups.end(), rng);
            vector<vector<Clue>> on;
            for (auto &g : groups) { on.push_back(g); if (!clear(on)) on.pop_back(); }
            on_ = false;
            if (!solvable(on) || (s.load && sc > s.load * 1.25 + 2)) break;
            on_ = true;
            for (int chunk = max(1, (int)on.size() / 3); chunk >= 1; chunk /= 2)
                for (int i = 0; i < (int)on.size();) {
                    vector<vector<Clue>> less;
                    for (int j = 0; j < (int)on.size(); j++) if (j < i || j >= i + chunk) less.push_back(on[j]);
                    if (solvable(less)) on = less; else i += chunk;
                }
            if (!solvable(on)) break;
            vector<Clue> all = flat(on);
            map<int, int> cnt; for (auto &k : all) cnt[k.type]++;
            bool within = true;
            for (int t = 0; t < NTYPES; t++) if (s.clue.count(TN[t]) && (cnt[t] < s.clue.at(TN[t]).first || cnt[t] > s.clue.at(TN[t]).second)) within = false;
            if (!within) continue;
            one++;
            double cost = fabs(sc - s.target) + 0.45 * on.size() + (same.size() == 1 && !s.match ? 1.5 : 0);
            // Effort as asked, a way in that can be found, one step that opens a good part of the pane, and few clues.
            if (s.load) cost = 5 * fabs(log((sc + 4) / (s.load + 4))) + 9.0 * all.size() / b.n + dullness(s, b, sol, all) + 0.06 * max(0, path.first - 8)
                + 2 * max(0.0, 0.3 - double(path.leap) / b.edges.size()) + 0.15 * path.ifs + (path.looks + path.ifs < 2 ? 1 : 0);
            string key; for (int i = 0; i < b.n; i++) for (int e : b.nb[i]) key += e >= 0 && own[e] != own[i] ? '1' : '0';
            if (best.count(key) && best[key].first <= cost) continue;
            if (best.size() >= 40) { double worst = 0; for (auto &q : best) worst = max(worst, q.second.first); if (cost >= worst) continue; }
            if (idleRule(s, b, all, sol)) continue;
            if (s.load) { Problem p(s, b, all, false); p.enumerate(); if (p.count(2, 400000) != 1) continue; }
            best[key] = {cost, toJson(s, b, mask, sol, own, all, tr, sc)};
            top = min(top, cost);
        }
    }
    vector<pair<double, string>> out; for (auto &q : best) out.push_back(q.second);
    sort(out.begin(), out.end());
    fprintf(stderr, "%-6s answers=%ld sound=%ld unique=%ld kept=%zu best=%.2f\n", s.id.c_str(), made, sound, one, out.size(), out.empty() ? 99.0 : out[0].first);
    for (size_t i = 0; i < out.size() && i < 12; i++) puts(out[i].second.c_str());
    return out.empty();
}

// Reads finished panes as spec lines with given=type:a:b:n and prints how a person gets through each.
static int walkAll(const char *path) {
    ifstream f(path); string line;
    while (getline(f, line)) {
        size_t at = line.find(" given=");
        Spec s = parseSpec(line.substr(0, at));
        Board b; b.build(s.w, s.h, s.mask);
        vector<Clue> all;
        for (auto &g : split(line.substr(at + 7), ',')) {
            auto v = split(g, ':'); int t = find(TN, TN + NTYPES, v[0]) - TN;
            all.push_back({t, stoi(v[1]), stoi(v[2]), t == POLY ? shapeId(parseShape(v[3])) : stoi(v[3])});
        }
        Problem p(s, b, all, false); p.enumerate();
        auto w = p.walk();
        printf("%s %d %d %d %d %d %d %d %d %.1f %d\n", s.id.c_str(), w.done, w.first, w.wide, w.widest, w.looks, w.ifs, w.easy, w.leap, w.load, (int)p.cands.size());
        fflush(stdout);
    }
    return 0;
}

int main(int argc, char **argv) {
    if (argc == 3 && string(argv[1]) == "walk") return walkAll(argv[2]);
    if (argc < 5) { fprintf(stderr, "gen specs id seconds seed\n"); return 2; }
    ifstream f(argv[1]); string line, id = argv[2]; Spec s; bool ok = false;
    while (getline(f, line)) if (line.size() && line[0] != '#') { stringstream ss(line); string t; ss >> t; if (t == id) { s = parseSpec(line); ok = true; } }
    if (!ok) { fprintf(stderr, "no spec %s\n", id.c_str()); return 2; }
    double limit = atof(argv[3]), t0 = now();
    rng.seed(hash<string>()(id) ^ (u64)atoll(argv[4]) * 0x9E3779B97F4A7C15ull);
    if (!s.fold.empty()) return compose(s, limit);

    double bestCost = 1e9, bestScore = 0; string bestJson; int tries = 0, uniq = 0; long why[8] = {0};
    while (now() - t0 < limit) {
        tries++;
        vector<string> mask = makeMask(s);
        Board b; b.build(s.w, s.h, mask);
        if (b.n > 128) { fprintf(stderr, "%s: %d cells\n", id.c_str(), b.n); return 2; }
        Problem gen(s, b, {}, true);
        gen.cap = 300000;
        // Rose and solitude are decided after sampling, so sample without them.
        if (!s.loopy) { gen.enumerate(); if (gen.overflow || gen.cands.empty()) continue; }
        Problem probe(s, b, {}, false);
        bool bounded = probe.hi <= 8 || s.boxy || s.loopy;
        vector<Cand> base;
        for (int rep = 0; rep < (s.holes && !s.loopy ? 2 : 12) && now() - t0 < limit; rep++) {
            gen.shuffleOrder = true;
            vector<Cand> sol;
            if (s.loopy) { sol = loops(gen); if (sol.empty()) continue; }
            else { if (gen.count(1, 3000) != 1) continue; sol = gen.solution; }
            if (sol.size() < 2) continue;
            map<int, int> same; int most = 0; for (auto &c : sol) most = max(most, ++same[c.shape]);
            if (most > s.maxSame) continue;
            vector<int> own(b.n);
            for (size_t r = 0; r < sol.size(); r++) for (int i = 0; i < b.n; i++) if (sol[r].m >> i & 1) own[i] = r;

            vector<Clue> fixed, opt;
            auto pick = [&](Mask m) { int k = rnd(pop(m)); while (k--) m &= m - 1; return low(m); };
            if (s.rose) {
                bool fits = true;
                for (auto &c : sol) {
                    if (c.size < s.rose) { fits = false; break; }
                    Mask m = c.m; for (int k = 0; k < s.rose; k++) { int i = pick(m); m &= ~(Mask(1) << i); fixed.push_back({ROSE, i, 0, k}); }
                }
                if (!fits) continue;
            }
            auto want = [&](const char *t) { return s.clue.count(t) && s.clue[t].second > 0; };
            auto compassOf = [&](int i) {
                int packed = 0, shown = 1 + rnd(4), order[4] = {0, 1, 2, 3};
                shuffle(order, order + 4, rng);
                for (int k = 0; k < 4; k++) packed |= (k < shown ? pop(sol[own[i]].m & b.side[i][order[k]]) : 255) << (8 * order[k]);
                return packed;
            };
            bool single = s.solitude >= 0;
            if (single) for (auto &c : sol) {
                vector<int> kinds;
                for (int t : {AREA, POLY, PALI, COMPASS}) if (want(TN[t]) && (t != POLY || c.size >= 2)) kinds.push_back(t);
                int i = pick(c.m), t = kinds.empty() || rnd(100) < s.solitude ? ROSE : kinds[rnd(kinds.size())];
                fixed.push_back({t, i, 0, t == AREA ? c.size : t == POLY ? c.shape : t == PALI ? sidePattern(b, i, c.m) : t == COMPASS ? compassOf(i) : 0});
            }
            Mask symbols = 0; for (auto &k : fixed) symbols |= Mask(1) << k.a;
            Mask used = symbols;
            if (!single && want("area")) for (auto &c : sol) { Mask m = c.m & ~used; if (m) { int i = pick(m); used |= Mask(1) << i; opt.push_back({AREA, i, 0, c.size}); } }
            if (!single && want("poly")) for (auto &c : sol) { Mask m = c.m & ~used; if (m && c.size >= 2) { int i = pick(m); used |= Mask(1) << i; opt.push_back({POLY, i, 0, c.shape}); } }
            if (!single && want("palisade")) for (int i = 0; i < b.n; i++) if (!(used >> i & 1)) opt.push_back({PALI, i, 0, sidePattern(b, i, sol[own[i]].m)});
            if (!single && want("compass")) for (int i = 0; i < b.n; i++) if (!(used >> i & 1) && rnd(3) == 0) {
                used |= Mask(1) << i; opt.push_back({COMPASS, i, 0, compassOf(i)});
            }
            if (want("watch")) for (size_t v = 0; v < b.verts.size(); v++) { set<int> o; for (int j : b.verts[v]) o.insert(own[j]); opt.push_back({WATCH, (int)v, 0, (int)o.size()}); }
            for (size_t e = 0; e < b.edges.size(); e++) {
                int p = b.edges[e][0], q = b.edges[e][1]; if (own[p] == own[q]) continue;
                Cand &A = sol[own[p]], &B = sol[own[q]];
                vector<Clue> c;
                if (want("gemini") && A.shape == B.shape) c.push_back({GEM, p, q, 0});
                if (want("delta") && A.shape != B.shape) c.push_back({DELTA, p, q, 0});
                if (want("ineq") && A.size != B.size) c.push_back(A.size > B.size ? Clue{INEQ, p, q, 0} : Clue{INEQ, q, p, 0});
                if (want("diff") && (A.size != B.size || rnd(3) == 0)) c.push_back({DIFF, p, q, abs(A.size - B.size)});
                if (!c.empty()) opt.push_back(c[rnd(c.size())]);
            }
            shuffle(opt.begin(), opt.end(), rng);
            // One clue to a cell. Symbols move, so this has to be asked again each time.
            auto onCell = [](const Clue &k) { return k.type <= PALI || k.type == COMPASS; };
            auto room = [&](const Clue &k) {
                auto there = [&](const Clue &f) { return (onCell(f) || f.type == ROSE) && f.a == k.a; };
                return !onCell(k) || (none_of(fixed.begin(), fixed.end(), there) && none_of(opt.begin(), opt.end(), there));
            };
            vector<Clue> pool = opt;
            map<int, int> held;
            opt.clear();
            for (size_t i = 0; i < pool.size();) {
                int t = pool[i].type;
                if (held[t] < s.clue[TN[t]].first && room(pool[i])) { held[t]++; opt.push_back(pool[i]); pool.erase(pool.begin() + i); } else i++;
            }
            if (bounded && base.empty()) {
                Spec s2 = s; s2.rose = 0; s2.solitude = -1; Problem q(s2, b, {}, false); q.enumerate(); base = q.cands; if (base.empty()) break; }
            double sc = 0; int tr = 9;
            auto solvable = [&](const vector<Clue> &o) {
                vector<Clue> all = fixed; all.insert(all.end(), o.begin(), o.end());
                Problem p(s, b, all, false);
                if (bounded) p.refilter(base); else p.enumerate();
                if (p.overflow) { why[0]++; return false; }
                if (p.count(2, 4000) != 1) { why[p.aborted ? 1 : 2]++; return false; }
                double z = 0; int g = p.grade(min(s.tier, 2), z);
                if (s.tier >= 3 && g == 9) { g = 3; z = 8 + log2(1.0 + p.nodes) * 2 + log2(1.0 + p.cands.size()) * 0.5 + b.n * 0.06; }
                if (g > s.tier) { why[3]++; return false; }
                sc = z; tr = g; return true;
            };
            // Each second answer is ruled out by a clue it breaks, or by moving a symbol inside its piece.
            for (int k = 0; k < 90 && now() - t0 < limit; k++) {
                vector<Clue> all = fixed; all.insert(all.end(), opt.begin(), opt.end());
                Problem p(s, b, all, false);
                if (bounded) p.refilter(base); else p.enumerate();
                if (p.overflow) break;
                int c = p.count(2, 6000);
                vector<int> fit;
                if (c == 1) {
                    double z = 0;
                    if (s.tier >= 3 || p.grade(2, z) <= s.tier) break;
                    for (size_t i = 0; i < pool.size(); i++) if (held[pool[i].type] < s.clue[TN[pool[i].type]].second + 2 && room(pool[i])) fit.push_back(i);
                } else if (c != 2 && p.found < 1) {
                    for (size_t i = 0; i < pool.size(); i++) if (held[pool[i].type] < s.clue[TN[pool[i].type]].second + 2 && room(pool[i])) fit.push_back(i);
                } else {
                    auto same = [&](const vector<Cand> &v) { for (auto &c : v) { bool in = false; for (auto &d : sol) in |= d.m == c.m; if (!in) return false; } return true; };
                    const vector<Cand> &wrong = !same(p.solution) ? p.solution : p.second;
                    if (wrong.empty()) break;
                    vector<pair<int, int>> moves;
                    for (size_t f = 0; f < fixed.size(); f++) if (fixed[f].type == ROSE) for (int i = 0; i < b.n; i++) if (own[i] == own[fixed[f].a] && !(used >> i & 1) && none_of(opt.begin(), opt.end(), [&](const Clue &k) { return onCell(k) && k.a == i; })) {
                        for (auto &c : wrong) if ((c.m >> i & 1) != (c.m >> fixed[f].a & 1)) { moves.push_back({(int)f, i}); break; }
                    }
                    for (size_t i = 0; i < pool.size(); i++) if (held[pool[i].type] < s.clue[TN[pool[i].type]].second + 2 && room(pool[i]) && !holds(b, wrong, pool[i])) fit.push_back(i);
                    if (!moves.empty() && (fit.empty() || rnd(3))) {
                        auto mv = moves[rnd(moves.size())];
                        used &= ~(Mask(1) << fixed[mv.first].a); used |= Mask(1) << mv.second;
                        fixed[mv.first].a = mv.second;
                        for (size_t i = 0; i < pool.size();) if (pool[i].type != WATCH && (pool[i].type < GEM || pool[i].type > DIFF) && pool[i].a == mv.second) pool.erase(pool.begin() + i); else i++;
                        continue;
                    }
                }
                if (fit.empty()) break;
                int i = fit[rnd(fit.size())];
                held[pool[i].type]++; opt.push_back(pool[i]); pool.erase(pool.begin() + i);
            }
            if (!solvable(opt)) continue;
            uniq++;
            map<int, int> cnt; for (auto &k : opt) cnt[k.type]++;
            if (single) for (auto &k : fixed) cnt[k.type]++;
            for (int chunk = max(1, (int)opt.size() / 4); chunk >= 1; chunk /= 2) {
                for (int i = 0; i < (int)opt.size() && now() - t0 < limit * 1.3;) {
                    vector<Clue> o2; map<int, int> c2 = cnt;
                    for (int j = 0; j < (int)opt.size(); j++) if (j < i || j >= i + chunk) o2.push_back(opt[j]); else c2[opt[j].type]--;
                    bool okMin = true; for (auto &k : s.clue) for (int t = 0; t < NTYPES; t++) if (k.first == TN[t] && c2[t] < min(k.second.first, cnt[t])) okMin = false;
                    if (okMin && solvable(o2)) { opt = o2; cnt = c2; } else i += chunk;
                }
            }
            bool within = true;
            for (auto &k : s.clue) for (int t = 0; t < NTYPES; t++) if (k.first == TN[t] && (cnt[t] < k.second.first || cnt[t] > k.second.second)) within = false;
            if (!within) { why[4]++; continue; }
            if (!solvable(opt)) continue;
            vector<Clue> all = fixed; all.insert(all.end(), opt.begin(), opt.end());
            double cost = fabs(sc - s.target) + 0.05 * opt.size() + dullness(s, b, sol, all);
            if (cost >= bestCost) continue;
            int spare = 0;  // clues that only their minimum keeps
            for (size_t i = 0; i < opt.size(); i++) { vector<Clue> o2 = opt; o2.erase(o2.begin() + i); spare += solvable(o2); }
            cost += 0.6 * spare;
            if (!solvable(opt) || cost >= bestCost ) continue;
            if (idleRule(s, b, all, sol)) { why[5]++; continue; }
            bestCost = cost;
            bestJson = toJson(s, b, mask, sol, own, all, tr, sc);
            bestScore = sc;
            if (cost - 0.05 * opt.size() < 0.6) goto done;
        }
    }
done:
    fprintf(stderr, "%-6s tries=%d solvable=%d cost=%.2f score=%.1f %.0fs (big %ld deep %ld many %ld hard %ld count %ld idle %ld) %s\n", id.c_str(), tries, uniq, min(bestCost, 99.0), bestScore, now() - t0, why[0], why[1], why[2], why[3], why[4], why[5], bestJson.empty() ? "NONE" : "ok");
    if (bestJson.empty()) return 1;
    puts(bestJson.c_str());
    return 0;
}
