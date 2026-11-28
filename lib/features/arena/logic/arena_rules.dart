enum DuelPhase { ready, solo, pair, won, lost }

enum Move { rush, plunge, cast }

enum Control { left, right, jump, dash, strike }

const floor = 194.0;
const arenaWidth = 384.0;
const wallWidth = 9.0;
const ledgeLeft = 54.0;
const ledgeRight = arenaWidth - ledgeLeft;
const bossRadius = 10.0;
const rushDistance = ledgeRight - ledgeLeft - 2 * bossRadius;
// One Unity world unit occupies 16 logical pixels in this arena.
const pixelsPerUnit = 16.0;
const runSpeed = 8.3 * pixelsPerUnit;
const jumpSpeed = 16.65 * pixelsPerUnit;
const dashSpeed = 20 * pixelsPerUnit;
const gravity = 60 * .79 * pixelsPerUnit;
const terminalSpeed = 20 * pixelsPerUnit;
const tick = .02;
