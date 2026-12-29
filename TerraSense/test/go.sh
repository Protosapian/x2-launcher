export DOTNET_ROOT=/opt/dotnet8 PATH=/opt/dotnet8:$PATH
rm -f /tmp/test.log; cp ~/testsave/t.* ~/testsave/Worlds/; cd ~/tml
dotnet tModLoader.dll -server -tmlsavedirectory ~/testsave -savedirectory ~/testsave -world ~/testsave/Worlds/t.wld -players 2 -port 7999 -nosteam < <(sleep 90) > /tmp/server.log 2>&1 &
P=$!
for i in $(seq ${T:-60}); do sleep 1; grep -q '^RESULT' /tmp/test.log 2>/dev/null && break; kill -0 $P 2>/dev/null || break; done
kill $P 2>/dev/null; grep -E "^FAIL|^RESULT" /tmp/test.log | cut -c1-${W:-330} | tail -${N:-14}
