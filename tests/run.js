// Runs test.lua on Elune with the sources as globals: LIBSTUB_SRC, and LIB_FILES and REV1_FILES in lib.xml order.
const { run } = require("./elune");
const fs = require("fs"), path = require("path");
const root = path.join(__dirname, "..");
const read = (file) => fs.readFileSync(path.join(root, file), "utf8");
const files = (dir) => [...read(dir + "/lib.xml").matchAll(/<Script file="([^"]+)"/g)]
  .map((m) => ({ name: m[1], src: read(dir + "/" + m[1]) }));
const LIB_FILES = files("LibFrameBroker-1.0");
const REV1_FILES = files("tests/rev1"); // version 0.1 as it went into the first addon
run({ script: path.join(__dirname, "test.lua"), globals: { LIBSTUB_SRC: read("Libs/LibStub/LibStub.lua"), LIB_FILES, REV1_FILES } });
