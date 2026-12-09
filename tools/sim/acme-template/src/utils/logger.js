function log(level, message, fields = {}) {
  const line = JSON.stringify({ level, message, ...fields, at: new Date().toISOString() });
  console.log(line);
}

module.exports = {
  info: (message, fields) => log("info", message, fields),
  warn: (message, fields) => log("warn", message, fields),
  error: (message, fields) => log("error", message, fields),
};
