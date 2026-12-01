// Exits with an error message if this Node.js version has no built-in SQLite.
try {
  require("node:sqlite");
} catch {
  console.error(`Node.js ${process.versions.node} is too old. BiteRadius needs Node.js 22.13 or newer.`);
  console.error("Download the current LTS from https://nodejs.org");
  process.exit(1);
}
