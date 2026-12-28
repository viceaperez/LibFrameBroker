// Every addon of ours that embeds the library, loaded together with FrameBroker in FrameBroker's stand-in client.
// Runs on the folders next to this repo; those that are missing are skipped. Usage: node adopters.js
const { run } = require("./elune");
const fs = require("fs"), path = require("path");
const dev = path.join(__dirname, "..", "..");
const load = (dir, toc) => fs.readFileSync(path.join(dir, toc), "utf8").split(/\r?\n/)
  .map((l) => l.trim().replace(/\\/g, "/")).filter((l) => l && !l.startsWith("#"))
  .flatMap((f) => !f.endsWith(".xml") ? [f]
    : [...fs.readFileSync(path.join(dir, f), "utf8").matchAll(/<Script file="([^"]+)"/g)].map((m) => path.posix.join(path.posix.dirname(f), m[1])))
  .map((name) => ({ name, src: fs.readFileSync(path.join(dir, name), "utf8") }));
const ADDONS = {};
for (const [name, folders] of Object.entries({ FrameBroker: ["FrameBroker"], ForeverSpeed: ["ForeverSpeed-fbl"], PartyAlert: ["PartyAlert-fbl-v1.1"], OpenChat: ["OpenChat-fbl"] })) {
  const dir = folders.map((f) => path.join(dev, f)).find((d) => fs.existsSync(path.join(d, name + ".toc")));
  if (dir) ADDONS[name] = load(dir, name + ".toc"); else console.log("skipped: " + name);
}
if (!ADDONS.FrameBroker) process.exit(0);
// Of OpenChat only the library and the copy window: the rest needs Blizzard's chat code (its own tests have that).
if (ADDONS.OpenChat) ADDONS.OpenChat = ADDONS.OpenChat.filter((f) => /^Libs\/|CopyBox/.test(f.name));
run({ script: path.join(__dirname, "adopters.lua"),
  globals: { ADDONS, GAME_SRC: fs.readFileSync(path.join(dev, "FrameBroker", "tests", "game.lua"), "utf8") } });
