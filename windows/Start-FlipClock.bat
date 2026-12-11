@echo off
rem Flip Clock launcher: opens index.html (next to this file) in its own Edge window.
rem Works offline. Edge ships with Windows 10/11.
set "HERE=%~dp0"
set "PAGE=%HERE:\=/%index.html"
start "" msedge --app="file:///%PAGE%"
