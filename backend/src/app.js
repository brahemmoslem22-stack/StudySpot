const express = require('express');
const path = require('path');
const cors = require('cors');
const config = require('./config');
const { notFoundRoute, errorHandler } = require('./middleware/errors');

const app = express();
app.use(cors());
app.use(express.json({ limit: '1mb' }));

app.get('/api/health', (req, res) => res.json({ ok: true }));
app.use('/api/auth', require('./routes/auth'));
app.use('/api/users', require('./routes/users'));
app.use('/api/spots', require('./routes/spots'));
app.use('/api/groups', require('./routes/groups'));
app.use('/api/friends', require('./routes/friends'));
app.use('/api/chat', require('./routes/chat'));
app.use('/api', require('./routes/documents')); // /api/catalog and /api/documents

// Show the web version of the app (used in GitHub Codespaces), when it has been built.
if (config.webDir) app.use(express.static(path.resolve(config.webDir)));

app.use(notFoundRoute);
app.use(errorHandler);

module.exports = app;
