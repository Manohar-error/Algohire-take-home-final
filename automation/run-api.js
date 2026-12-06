// Runs the chained Restful-booker flow with Newman.
// Credentials are read from environment variables only and passed straight to Newman; nothing is written to disk.
const newman = require('newman');
const path = require('path');

const { RB_USERNAME, RB_PASSWORD, RB_BASE_URL } = process.env;
if (!RB_USERNAME || !RB_PASSWORD) {
  console.error('Set RB_USERNAME and RB_PASSWORD first (see README). They are never stored in the repo.');
  process.exit(1);
}

newman.run({
  collection: require(path.join(__dirname, '..', 'api', 'collection.json')),
  environment: require(path.join(__dirname, '..', 'api', 'environment.json')),
  envVar: [
    { key: 'username', value: RB_USERNAME },
    { key: 'password', value: RB_PASSWORD },
    ...(RB_BASE_URL ? [{ key: 'baseUrl', value: RB_BASE_URL }] : []),
  ],
  folder: process.argv[2] || '1 Chained flow (needs credentials)',
  reporters: ['cli', 'json'],
  reporter: { json: { export: path.join(__dirname, 'newman-report.json') } },
  delayRequest: 200,
}, (err, summary) => {
  if (err) { console.error(err); process.exit(1); }
  process.exit(summary.run.failures.length ? 1 : 0);
});
