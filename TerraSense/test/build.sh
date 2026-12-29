export DOTNET_ROOT=/opt/dotnet8 PATH=/opt/dotnet8:$PATH
rm -rf /tmp/tt; mkdir -p /tmp/tt; cp -r ~/ts/TerraSense /tmp/tt/; cp ~/ts/test/${1:-Test}.cs /tmp/tt/TerraSense/; sed -i 's/side = Client/side = Both/' /tmp/tt/TerraSense/build.txt
cd ~/tml; dotnet tModLoader.dll -server -build /tmp/tt/TerraSense -tmlsavedirectory ~/testsave -savedirectory ~/testsave 2>&1 | grep -iE 'error|warn' | tee /tmp/b | head -8; ! grep -q " error " /tmp/b || exit 1
