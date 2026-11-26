@echo off
setlocal
rem CHANGE THE BELOW TO YOUR MYSQL PATH 
set MYSQL="C:\xampp\mysql\bin\mysql.exe"
rem CHANGE THE BELOW TO YOUR ARCHERY CLUB DB NAME!!!!!
set DB=archeryclub_ddp

echo Running 03_archery_edge_cases.sql against %DB% with MYSQL path %MYSQL%
%MYSQL% -u root --protocol=tcp %DB% --force < "%~dp003_archery_edge_cases.sql" > "%~dp0edge_case_output.txt" 2>&1


echo Full transcript of every command
echo   %~dp0edge_case_output.txt
endlocal
pause
