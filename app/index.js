const express = require('express');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = 80;
const startTime = Date.now();

function getUptime() {
	const totalSeconds = Math.floor((Date.now() - startTime) / 1000);
	const hours = Math.floor(totalSeconds / 3600);
	const minutes = Math.floor((totalSeconds % 3600) / 60);
	const seconds = totalSeconds % 60;
	return `${hours}h ${minutes}m ${seconds}s`;
}

function getVersion() {
	try {
		return fs.readFileSync(path.join(__dirname, 'version.txt'), 'utf8').trim();
	} catch {
		return 'unknown';
	}
}

app.get('/api/health', (req, res) => {
	res.json({
		status: 'ok',
		version: getVersion(),
		uptime: getUptime(),
		timestamp: new Date().toISOString()
	});
});

app.get('/', (req, res) => {
	const version = getVersion();
	const uptime = getUptime();
	const deployTime = new Date().toISOString().replace('T', ' ').split('.')[0];

	res.send(`<!DOCTYPE html>
<html lang="en">
<head>
	<meta charset="UTF-8">
	<meta name="viewport" content="width=device-width, initial-scale=1.0">
	<title>Deployment Dashboard</title>
	<style>
		* { margin: 0; padding: 0; box-sizing: border-box; }
		body {
			font-family: 'Segoe UI', sans-serif;
			background: #0f1117;
			color: #e2e8f0;
			display: flex;
			justify-content: center;
			align-items: center;
			min-height: 100vh;
		}
		.card {
			background: #1a1d27;
			border: 1px solid #2d3148;
			border-radius: 16px;
			padding: 48px;
			width: 480px;
			box-shadow: 0 4px 32px rgba(0,0,0,0.4);
		}
		.header {
			display: flex;
			align-items: center;
			gap: 12px;
			margin-bottom: 40px;
		}
		.rocket { font-size: 28px; }
		h1 { font-size: 22px; font-weight: 600; color: #ffffff; }
		.subtitle { font-size: 13px; color: #64748b; margin-top: 2px; }
		.row {
			display: flex;
			justify-content: space-between;
			align-items: center;
			padding: 16px 0;
			border-bottom: 1px solid #2d3148;
		}
		.row:last-child { border-bottom: none; }
		.label { font-size: 14px; color: #64748b; }
		.value { font-size: 14px; font-weight: 500; color: #e2e8f0; }
		.badge {
			background: #0d2b1e;
			color: #34d399;
			padding: 4px 12px;
			border-radius: 99px;
			font-size: 13px;
			font-weight: 600;
			display: flex;
			align-items: center;
			gap: 6px;
		}
		.dot {
			width: 7px; height: 7px;
			background: #34d399;
			border-radius: 50%;
			animation: pulse 2s infinite;
		}
		@keyframes pulse {
			0%, 100% { opacity: 1; }
			50% { opacity: 0.4; }
		}
		.version-tag {
			background: #1e2a45;
			color: #60a5fa;
			padding: 4px 12px;
			border-radius: 99px;
			font-size: 13px;
			font-weight: 600;
			font-family: monospace;
		}
		.footer {
			margin-top: 32px;
			text-align: center;
			font-size: 12px;
			color: #334155;
		}
	</style>
</head>
<body>
	<div class="card">
		<div class="header">
			<span class="rocket">🚀</span>
			<div>
				<h1>Deployment Dashboard</h1>
				<div class="subtitle">AWS EC2 · us-east-1 · Siddhan Intelligence Assessment</div>
			</div>
		</div>

		<div class="row">
			<span class="label">Status</span>
			<span class="badge"><span class="dot"></span> Online</span>
		</div>
		<div class="row">
			<span class="label">Version</span>
			<span class="version-tag">${version}</span>
		</div>
		<div class="row">
			<span class="label">Uptime</span>
			<span class="value">${uptime}</span>
		</div>
		<div class="row">
			<span class="label">Last Deploy</span>
			<span class="value">${deployTime} UTC</span>
		</div>
		<div class="row">
			<span class="label">Health Check</span>
			<span class="value"><a href="/api/health" style="color:#60a5fa;">/api/health</a></span>
		</div>

		<div class="footer">Deployed via GitHub Actions · Infrastructure by Terraform</div>
	</div>
</body>
</html>`);
});

app.listen(PORT, () => {
	console.log(`Dashboard running on port ${PORT}`);
	console.log(`Version: ${getVersion()}`);
});
