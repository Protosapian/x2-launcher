export DOTNET_ROOT=/opt/dotnet8 PATH=/opt/dotnet8:$PATH
rm -rf /tmp/tt; mkdir -p /tmp/tt; cp -r ~/ts/TerraSense /tmp/tt/; cp ~/ts/test/Test.cs /tmp/tt/TerraSense/; sed -i 's/side = Client/side = Both/' /tmp/tt/TerraSense/build.txt; rm -f /tmp/test.log
mkdir -p ~/testsave; cd ~/tml
timeout 100 dotnet tModLoader.dll -server -build /tmp/tt/TerraSense -tmlsavedirectory ~/testsave -savedirectory ~/testsave 2>&1 | grep -iE 'error|warn' | head -30
echo '["TerraSense"]' > ~/testsave/Mods/enabled.json
mkdir -p ~/testsave/Worlds; [ -f ~/testsave/t.wld ] && cp ~/testsave/t.wld ~/testsave/Worlds/t.wld && cp ~/testsave/t.twld ~/testsave/Worlds/ 2>/dev/null
timeout ${T:-110} dotnet tModLoader.dll -server -tmlsavedirectory ~/testsave -savedirectory ~/testsave -world ~/testsave/Worlds/t.wld -autocreate 1 -worldname t -players 2 -port 7999 -nosteam < <(sleep 200) > /tmp/server.log 2>&1
cat /tmp/test.log 2>/dev/null || tail -30 /tmp/server.log
