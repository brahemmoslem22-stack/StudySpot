// A small error class: throw new AppError(404, 'Group not found') anywhere in a route.
// Express 5 catches errors thrown in async routes and sends them to errorHandler.
class AppError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function notFoundRoute(req, res) {
  res.status(404).json({ error: 'Route not found' });
}

// eslint-disable-next-line no-unused-vars
function errorHandler(err, req, res, next) {
  // Mongoose duplicate key, e.g. same email twice
  if (err.code === 11000) return res.status(409).json({ error: 'This already exists' });
  if (err.name === 'ValidationError') return res.status(400).json({ error: err.message });
  if (err.name === 'CastError') return res.status(400).json({ error: 'Invalid id' });
  if (err.code === 'LIMIT_FILE_SIZE') return res.status(413).json({ error: 'File is too big' });
  if (err.type === 'entity.parse.failed') return res.status(400).json({ error: 'Invalid JSON' });

  const status = err.status || 500;
  if (status >= 500) console.error(err);
  // Unexpected crashes stay hidden; errors we throw on purpose (AppError) keep their message
  const message = status >= 500 && !(err instanceof AppError) ? 'Something went wrong on the server' : err.message;
  res.status(status).json({ error: message, fields: err.fields });
}

module.exports = { AppError, notFoundRoute, errorHandler };
