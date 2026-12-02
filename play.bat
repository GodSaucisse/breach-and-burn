@echo off
rem Launches Breach & Burn from source. Tool paths come from tools\local\paths.cmd (machine-specific).
call "%~dp0tools\local\paths.cmd"
start "" "%GODOT%" --path "%~dp0"
