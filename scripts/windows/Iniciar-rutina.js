// Windows Script Host launcher: no console of its own, hidden child, real exit code.
var shell = new ActiveXObject("WScript.Shell");
var files = new ActiveXObject("Scripting.FileSystemObject");
var folder = files.GetParentFolderName(WScript.ScriptFullName);
var script = files.BuildPath(folder, "Ejecutar-rutina.ps1");
if (!files.FileExists(script)) WScript.Quit(2);
var powershell = shell.ExpandEnvironmentStrings("%WINDIR%") + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe";
var command = '"' + powershell + '" -NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "' + script + '"';
WScript.Quit(shell.Run(command, 0, true));
