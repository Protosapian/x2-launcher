.intel_syntax noprefix
.text
.globl f_DbgHelpCreateUserDump
f_DbgHelpCreateUserDump:
  lea r11,[rip+g_real+0]
  jmp forward_common
.globl f_DbgHelpCreateUserDumpW
f_DbgHelpCreateUserDumpW:
  lea r11,[rip+g_real+8]
  jmp forward_common
.globl f_EnumDirTree
f_EnumDirTree:
  lea r11,[rip+g_real+16]
  jmp forward_common
.globl f_EnumDirTreeW
f_EnumDirTreeW:
  lea r11,[rip+g_real+24]
  jmp forward_common
.globl f_EnumerateLoadedModules
f_EnumerateLoadedModules:
  lea r11,[rip+g_real+32]
  jmp forward_common
.globl f_EnumerateLoadedModules64
f_EnumerateLoadedModules64:
  lea r11,[rip+g_real+40]
  jmp forward_common
.globl f_EnumerateLoadedModulesEx
f_EnumerateLoadedModulesEx:
  lea r11,[rip+g_real+48]
  jmp forward_common
.globl f_EnumerateLoadedModulesExW
f_EnumerateLoadedModulesExW:
  lea r11,[rip+g_real+56]
  jmp forward_common
.globl f_EnumerateLoadedModulesW64
f_EnumerateLoadedModulesW64:
  lea r11,[rip+g_real+64]
  jmp forward_common
.globl f_ExtensionApiVersion
f_ExtensionApiVersion:
  lea r11,[rip+g_real+72]
  jmp forward_common
.globl f_FindDebugInfoFile
f_FindDebugInfoFile:
  lea r11,[rip+g_real+80]
  jmp forward_common
.globl f_FindDebugInfoFileEx
f_FindDebugInfoFileEx:
  lea r11,[rip+g_real+88]
  jmp forward_common
.globl f_FindDebugInfoFileExW
f_FindDebugInfoFileExW:
  lea r11,[rip+g_real+96]
  jmp forward_common
.globl f_FindExecutableImage
f_FindExecutableImage:
  lea r11,[rip+g_real+104]
  jmp forward_common
.globl f_FindExecutableImageEx
f_FindExecutableImageEx:
  lea r11,[rip+g_real+112]
  jmp forward_common
.globl f_FindExecutableImageExW
f_FindExecutableImageExW:
  lea r11,[rip+g_real+120]
  jmp forward_common
.globl f_FindFileInPath
f_FindFileInPath:
  lea r11,[rip+g_real+128]
  jmp forward_common
.globl f_FindFileInSearchPath
f_FindFileInSearchPath:
  lea r11,[rip+g_real+136]
  jmp forward_common
.globl f_GetSymLoadError
f_GetSymLoadError:
  lea r11,[rip+g_real+144]
  jmp forward_common
.globl f_GetTimestampForLoadedLibrary
f_GetTimestampForLoadedLibrary:
  lea r11,[rip+g_real+152]
  jmp forward_common
.globl f_ImageDirectoryEntryToData
f_ImageDirectoryEntryToData:
  lea r11,[rip+g_real+160]
  jmp forward_common
.globl f_ImageDirectoryEntryToDataEx
f_ImageDirectoryEntryToDataEx:
  lea r11,[rip+g_real+168]
  jmp forward_common
.globl f_ImageNtHeader
f_ImageNtHeader:
  lea r11,[rip+g_real+176]
  jmp forward_common
.globl f_ImageRvaToSection
f_ImageRvaToSection:
  lea r11,[rip+g_real+184]
  jmp forward_common
.globl f_ImageRvaToVa
f_ImageRvaToVa:
  lea r11,[rip+g_real+192]
  jmp forward_common
.globl f_ImagehlpApiVersion
f_ImagehlpApiVersion:
  lea r11,[rip+g_real+200]
  jmp forward_common
.globl f_ImagehlpApiVersionEx
f_ImagehlpApiVersionEx:
  lea r11,[rip+g_real+208]
  jmp forward_common
.globl f_MakeSureDirectoryPathExists
f_MakeSureDirectoryPathExists:
  lea r11,[rip+g_real+216]
  jmp forward_common
.globl f_MapDebugInformation
f_MapDebugInformation:
  lea r11,[rip+g_real+224]
  jmp forward_common
.globl f_MiniDumpReadDumpStream
f_MiniDumpReadDumpStream:
  lea r11,[rip+g_real+232]
  jmp forward_common
.globl f_MiniDumpWriteDump
f_MiniDumpWriteDump:
  lea r11,[rip+g_real+240]
  jmp forward_common
.globl f_RangeMapAddPeImageSections
f_RangeMapAddPeImageSections:
  lea r11,[rip+g_real+248]
  jmp forward_common
.globl f_RangeMapCreate
f_RangeMapCreate:
  lea r11,[rip+g_real+256]
  jmp forward_common
.globl f_RangeMapFree
f_RangeMapFree:
  lea r11,[rip+g_real+264]
  jmp forward_common
.globl f_RangeMapRead
f_RangeMapRead:
  lea r11,[rip+g_real+272]
  jmp forward_common
.globl f_RangeMapRemove
f_RangeMapRemove:
  lea r11,[rip+g_real+280]
  jmp forward_common
.globl f_RangeMapWrite
f_RangeMapWrite:
  lea r11,[rip+g_real+288]
  jmp forward_common
.globl f_RemoveInvalidModuleList
f_RemoveInvalidModuleList:
  lea r11,[rip+g_real+296]
  jmp forward_common
.globl f_ReportSymbolLoadSummary
f_ReportSymbolLoadSummary:
  lea r11,[rip+g_real+304]
  jmp forward_common
.globl f_SearchTreeForFile
f_SearchTreeForFile:
  lea r11,[rip+g_real+312]
  jmp forward_common
.globl f_SearchTreeForFileW
f_SearchTreeForFileW:
  lea r11,[rip+g_real+320]
  jmp forward_common
.globl f_SetCheckUserInterruptShared
f_SetCheckUserInterruptShared:
  lea r11,[rip+g_real+328]
  jmp forward_common
.globl f_SetSymLoadError
f_SetSymLoadError:
  lea r11,[rip+g_real+336]
  jmp forward_common
.globl f_StackWalk
f_StackWalk:
  lea r11,[rip+g_real+344]
  jmp forward_common
.globl f_StackWalk64
f_StackWalk64:
  lea r11,[rip+g_real+352]
  jmp forward_common
.globl f_StackWalkEx
f_StackWalkEx:
  lea r11,[rip+g_real+360]
  jmp forward_common
.globl f_SymAddSourceStream
f_SymAddSourceStream:
  lea r11,[rip+g_real+368]
  jmp forward_common
.globl f_SymAddSourceStreamA
f_SymAddSourceStreamA:
  lea r11,[rip+g_real+376]
  jmp forward_common
.globl f_SymAddSourceStreamW
f_SymAddSourceStreamW:
  lea r11,[rip+g_real+384]
  jmp forward_common
.globl f_SymAddSymbol
f_SymAddSymbol:
  lea r11,[rip+g_real+392]
  jmp forward_common
.globl f_SymAddSymbolW
f_SymAddSymbolW:
  lea r11,[rip+g_real+400]
  jmp forward_common
.globl f_SymAddrIncludeInlineTrace
f_SymAddrIncludeInlineTrace:
  lea r11,[rip+g_real+408]
  jmp forward_common
.globl f_SymCleanup
f_SymCleanup:
  lea r11,[rip+g_real+416]
  jmp forward_common
.globl f_SymCompareInlineTrace
f_SymCompareInlineTrace:
  lea r11,[rip+g_real+424]
  jmp forward_common
.globl f_SymDeleteSymbol
f_SymDeleteSymbol:
  lea r11,[rip+g_real+432]
  jmp forward_common
.globl f_SymDeleteSymbolW
f_SymDeleteSymbolW:
  lea r11,[rip+g_real+440]
  jmp forward_common
.globl f_SymEnumLines
f_SymEnumLines:
  lea r11,[rip+g_real+448]
  jmp forward_common
.globl f_SymEnumLinesW
f_SymEnumLinesW:
  lea r11,[rip+g_real+456]
  jmp forward_common
.globl f_SymEnumProcesses
f_SymEnumProcesses:
  lea r11,[rip+g_real+464]
  jmp forward_common
.globl f_SymEnumSourceFileTokens
f_SymEnumSourceFileTokens:
  lea r11,[rip+g_real+472]
  jmp forward_common
.globl f_SymEnumSourceFiles
f_SymEnumSourceFiles:
  lea r11,[rip+g_real+480]
  jmp forward_common
.globl f_SymEnumSourceFilesW
f_SymEnumSourceFilesW:
  lea r11,[rip+g_real+488]
  jmp forward_common
.globl f_SymEnumSourceLines
f_SymEnumSourceLines:
  lea r11,[rip+g_real+496]
  jmp forward_common
.globl f_SymEnumSourceLinesW
f_SymEnumSourceLinesW:
  lea r11,[rip+g_real+504]
  jmp forward_common
.globl f_SymEnumSym
f_SymEnumSym:
  lea r11,[rip+g_real+512]
  jmp forward_common
.globl f_SymEnumSymbols
f_SymEnumSymbols:
  lea r11,[rip+g_real+520]
  jmp forward_common
.globl f_SymEnumSymbolsEx
f_SymEnumSymbolsEx:
  lea r11,[rip+g_real+528]
  jmp forward_common
.globl f_SymEnumSymbolsExW
f_SymEnumSymbolsExW:
  lea r11,[rip+g_real+536]
  jmp forward_common
.globl f_SymEnumSymbolsForAddr
f_SymEnumSymbolsForAddr:
  lea r11,[rip+g_real+544]
  jmp forward_common
.globl f_SymEnumSymbolsForAddrW
f_SymEnumSymbolsForAddrW:
  lea r11,[rip+g_real+552]
  jmp forward_common
.globl f_SymEnumSymbolsW
f_SymEnumSymbolsW:
  lea r11,[rip+g_real+560]
  jmp forward_common
.globl f_SymEnumTypes
f_SymEnumTypes:
  lea r11,[rip+g_real+568]
  jmp forward_common
.globl f_SymEnumTypesByName
f_SymEnumTypesByName:
  lea r11,[rip+g_real+576]
  jmp forward_common
.globl f_SymEnumTypesByNameW
f_SymEnumTypesByNameW:
  lea r11,[rip+g_real+584]
  jmp forward_common
.globl f_SymEnumTypesW
f_SymEnumTypesW:
  lea r11,[rip+g_real+592]
  jmp forward_common
.globl f_SymEnumerateModules
f_SymEnumerateModules:
  lea r11,[rip+g_real+600]
  jmp forward_common
.globl f_SymEnumerateModules64
f_SymEnumerateModules64:
  lea r11,[rip+g_real+608]
  jmp forward_common
.globl f_SymEnumerateModulesW64
f_SymEnumerateModulesW64:
  lea r11,[rip+g_real+616]
  jmp forward_common
.globl f_SymEnumerateSymbols
f_SymEnumerateSymbols:
  lea r11,[rip+g_real+624]
  jmp forward_common
.globl f_SymEnumerateSymbols64
f_SymEnumerateSymbols64:
  lea r11,[rip+g_real+632]
  jmp forward_common
.globl f_SymEnumerateSymbolsW
f_SymEnumerateSymbolsW:
  lea r11,[rip+g_real+640]
  jmp forward_common
.globl f_SymEnumerateSymbolsW64
f_SymEnumerateSymbolsW64:
  lea r11,[rip+g_real+648]
  jmp forward_common
.globl f_SymFindDebugInfoFile
f_SymFindDebugInfoFile:
  lea r11,[rip+g_real+656]
  jmp forward_common
.globl f_SymFindDebugInfoFileW
f_SymFindDebugInfoFileW:
  lea r11,[rip+g_real+664]
  jmp forward_common
.globl f_SymFindExecutableImage
f_SymFindExecutableImage:
  lea r11,[rip+g_real+672]
  jmp forward_common
.globl f_SymFindExecutableImageW
f_SymFindExecutableImageW:
  lea r11,[rip+g_real+680]
  jmp forward_common
.globl f_SymFindFileInPath
f_SymFindFileInPath:
  lea r11,[rip+g_real+688]
  jmp forward_common
.globl f_SymFindFileInPathW
f_SymFindFileInPathW:
  lea r11,[rip+g_real+696]
  jmp forward_common
.globl f_SymFromAddr
f_SymFromAddr:
  lea r11,[rip+g_real+704]
  jmp forward_common
.globl f_SymFromAddrW
f_SymFromAddrW:
  lea r11,[rip+g_real+712]
  jmp forward_common
.globl f_SymFromIndex
f_SymFromIndex:
  lea r11,[rip+g_real+720]
  jmp forward_common
.globl f_SymFromIndexW
f_SymFromIndexW:
  lea r11,[rip+g_real+728]
  jmp forward_common
.globl f_SymFromInlineContext
f_SymFromInlineContext:
  lea r11,[rip+g_real+736]
  jmp forward_common
.globl f_SymFromInlineContextW
f_SymFromInlineContextW:
  lea r11,[rip+g_real+744]
  jmp forward_common
.globl f_SymFromName
f_SymFromName:
  lea r11,[rip+g_real+752]
  jmp forward_common
.globl f_SymFromNameW
f_SymFromNameW:
  lea r11,[rip+g_real+760]
  jmp forward_common
.globl f_SymFromToken
f_SymFromToken:
  lea r11,[rip+g_real+768]
  jmp forward_common
.globl f_SymFromTokenW
f_SymFromTokenW:
  lea r11,[rip+g_real+776]
  jmp forward_common
.globl f_SymFunctionTableAccess
f_SymFunctionTableAccess:
  lea r11,[rip+g_real+784]
  jmp forward_common
.globl f_SymFunctionTableAccess64
f_SymFunctionTableAccess64:
  lea r11,[rip+g_real+792]
  jmp forward_common
.globl f_SymFunctionTableAccess64AccessRoutines
f_SymFunctionTableAccess64AccessRoutines:
  lea r11,[rip+g_real+800]
  jmp forward_common
.globl f_SymGetFileLineOffsets64
f_SymGetFileLineOffsets64:
  lea r11,[rip+g_real+808]
  jmp forward_common
.globl f_SymGetHomeDirectory
f_SymGetHomeDirectory:
  lea r11,[rip+g_real+816]
  jmp forward_common
.globl f_SymGetHomeDirectoryW
f_SymGetHomeDirectoryW:
  lea r11,[rip+g_real+824]
  jmp forward_common
.globl f_SymGetLineFromAddr
f_SymGetLineFromAddr:
  lea r11,[rip+g_real+832]
  jmp forward_common
.globl f_SymGetLineFromAddr64
f_SymGetLineFromAddr64:
  lea r11,[rip+g_real+840]
  jmp forward_common
.globl f_SymGetLineFromAddrW64
f_SymGetLineFromAddrW64:
  lea r11,[rip+g_real+848]
  jmp forward_common
.globl f_SymGetLineFromInlineContext
f_SymGetLineFromInlineContext:
  lea r11,[rip+g_real+856]
  jmp forward_common
.globl f_SymGetLineFromInlineContextW
f_SymGetLineFromInlineContextW:
  lea r11,[rip+g_real+864]
  jmp forward_common
.globl f_SymGetLineFromName
f_SymGetLineFromName:
  lea r11,[rip+g_real+872]
  jmp forward_common
.globl f_SymGetLineFromName64
f_SymGetLineFromName64:
  lea r11,[rip+g_real+880]
  jmp forward_common
.globl f_SymGetLineFromNameW64
f_SymGetLineFromNameW64:
  lea r11,[rip+g_real+888]
  jmp forward_common
.globl f_SymGetLineNext
f_SymGetLineNext:
  lea r11,[rip+g_real+896]
  jmp forward_common
.globl f_SymGetLineNext64
f_SymGetLineNext64:
  lea r11,[rip+g_real+904]
  jmp forward_common
.globl f_SymGetLineNextW64
f_SymGetLineNextW64:
  lea r11,[rip+g_real+912]
  jmp forward_common
.globl f_SymGetLinePrev
f_SymGetLinePrev:
  lea r11,[rip+g_real+920]
  jmp forward_common
.globl f_SymGetLinePrev64
f_SymGetLinePrev64:
  lea r11,[rip+g_real+928]
  jmp forward_common
.globl f_SymGetLinePrevW64
f_SymGetLinePrevW64:
  lea r11,[rip+g_real+936]
  jmp forward_common
.globl f_SymGetModuleBase
f_SymGetModuleBase:
  lea r11,[rip+g_real+944]
  jmp forward_common
.globl f_SymGetModuleBase64
f_SymGetModuleBase64:
  lea r11,[rip+g_real+952]
  jmp forward_common
.globl f_SymGetModuleInfo
f_SymGetModuleInfo:
  lea r11,[rip+g_real+960]
  jmp forward_common
.globl f_SymGetModuleInfo64
f_SymGetModuleInfo64:
  lea r11,[rip+g_real+968]
  jmp forward_common
.globl f_SymGetModuleInfoW
f_SymGetModuleInfoW:
  lea r11,[rip+g_real+976]
  jmp forward_common
.globl f_SymGetModuleInfoW64
f_SymGetModuleInfoW64:
  lea r11,[rip+g_real+984]
  jmp forward_common
.globl f_SymGetOmapBlockBase
f_SymGetOmapBlockBase:
  lea r11,[rip+g_real+992]
  jmp forward_common
.globl f_SymGetOmaps
f_SymGetOmaps:
  lea r11,[rip+g_real+1000]
  jmp forward_common
.globl f_SymGetOptions
f_SymGetOptions:
  lea r11,[rip+g_real+1008]
  jmp forward_common
.globl f_SymGetScope
f_SymGetScope:
  lea r11,[rip+g_real+1016]
  jmp forward_common
.globl f_SymGetScopeW
f_SymGetScopeW:
  lea r11,[rip+g_real+1024]
  jmp forward_common
.globl f_SymGetSearchPath
f_SymGetSearchPath:
  lea r11,[rip+g_real+1032]
  jmp forward_common
.globl f_SymGetSearchPathW
f_SymGetSearchPathW:
  lea r11,[rip+g_real+1040]
  jmp forward_common
.globl f_SymGetSourceFile
f_SymGetSourceFile:
  lea r11,[rip+g_real+1048]
  jmp forward_common
.globl f_SymGetSourceFileFromToken
f_SymGetSourceFileFromToken:
  lea r11,[rip+g_real+1056]
  jmp forward_common
.globl f_SymGetSourceFileFromTokenW
f_SymGetSourceFileFromTokenW:
  lea r11,[rip+g_real+1064]
  jmp forward_common
.globl f_SymGetSourceFileToken
f_SymGetSourceFileToken:
  lea r11,[rip+g_real+1072]
  jmp forward_common
.globl f_SymGetSourceFileTokenW
f_SymGetSourceFileTokenW:
  lea r11,[rip+g_real+1080]
  jmp forward_common
.globl f_SymGetSourceFileW
f_SymGetSourceFileW:
  lea r11,[rip+g_real+1088]
  jmp forward_common
.globl f_SymGetSourceVarFromToken
f_SymGetSourceVarFromToken:
  lea r11,[rip+g_real+1096]
  jmp forward_common
.globl f_SymGetSourceVarFromTokenW
f_SymGetSourceVarFromTokenW:
  lea r11,[rip+g_real+1104]
  jmp forward_common
.globl f_SymGetSymFromAddr
f_SymGetSymFromAddr:
  lea r11,[rip+g_real+1112]
  jmp forward_common
.globl f_SymGetSymFromAddr64
f_SymGetSymFromAddr64:
  lea r11,[rip+g_real+1120]
  jmp forward_common
.globl f_SymGetSymFromName
f_SymGetSymFromName:
  lea r11,[rip+g_real+1128]
  jmp forward_common
.globl f_SymGetSymFromName64
f_SymGetSymFromName64:
  lea r11,[rip+g_real+1136]
  jmp forward_common
.globl f_SymGetSymNext
f_SymGetSymNext:
  lea r11,[rip+g_real+1144]
  jmp forward_common
.globl f_SymGetSymNext64
f_SymGetSymNext64:
  lea r11,[rip+g_real+1152]
  jmp forward_common
.globl f_SymGetSymPrev
f_SymGetSymPrev:
  lea r11,[rip+g_real+1160]
  jmp forward_common
.globl f_SymGetSymPrev64
f_SymGetSymPrev64:
  lea r11,[rip+g_real+1168]
  jmp forward_common
.globl f_SymGetSymbolFile
f_SymGetSymbolFile:
  lea r11,[rip+g_real+1176]
  jmp forward_common
.globl f_SymGetSymbolFileW
f_SymGetSymbolFileW:
  lea r11,[rip+g_real+1184]
  jmp forward_common
.globl f_SymGetTypeFromName
f_SymGetTypeFromName:
  lea r11,[rip+g_real+1192]
  jmp forward_common
.globl f_SymGetTypeFromNameW
f_SymGetTypeFromNameW:
  lea r11,[rip+g_real+1200]
  jmp forward_common
.globl f_SymGetTypeInfo
f_SymGetTypeInfo:
  lea r11,[rip+g_real+1208]
  jmp forward_common
.globl f_SymGetTypeInfoEx
f_SymGetTypeInfoEx:
  lea r11,[rip+g_real+1216]
  jmp forward_common
.globl f_SymGetUnwindInfo
f_SymGetUnwindInfo:
  lea r11,[rip+g_real+1224]
  jmp forward_common
.globl f_SymInitialize
f_SymInitialize:
  lea r11,[rip+g_real+1232]
  jmp forward_common
.globl f_SymInitializeW
f_SymInitializeW:
  lea r11,[rip+g_real+1240]
  jmp forward_common
.globl f_SymLoadModule
f_SymLoadModule:
  lea r11,[rip+g_real+1248]
  jmp forward_common
.globl f_SymLoadModule64
f_SymLoadModule64:
  lea r11,[rip+g_real+1256]
  jmp forward_common
.globl f_SymLoadModuleEx
f_SymLoadModuleEx:
  lea r11,[rip+g_real+1264]
  jmp forward_common
.globl f_SymLoadModuleExW
f_SymLoadModuleExW:
  lea r11,[rip+g_real+1272]
  jmp forward_common
.globl f_SymMatchFileName
f_SymMatchFileName:
  lea r11,[rip+g_real+1280]
  jmp forward_common
.globl f_SymMatchFileNameW
f_SymMatchFileNameW:
  lea r11,[rip+g_real+1288]
  jmp forward_common
.globl f_SymMatchString
f_SymMatchString:
  lea r11,[rip+g_real+1296]
  jmp forward_common
.globl f_SymMatchStringA
f_SymMatchStringA:
  lea r11,[rip+g_real+1304]
  jmp forward_common
.globl f_SymMatchStringW
f_SymMatchStringW:
  lea r11,[rip+g_real+1312]
  jmp forward_common
.globl f_SymNext
f_SymNext:
  lea r11,[rip+g_real+1320]
  jmp forward_common
.globl f_SymNextW
f_SymNextW:
  lea r11,[rip+g_real+1328]
  jmp forward_common
.globl f_SymPrev
f_SymPrev:
  lea r11,[rip+g_real+1336]
  jmp forward_common
.globl f_SymPrevW
f_SymPrevW:
  lea r11,[rip+g_real+1344]
  jmp forward_common
.globl f_SymQueryInlineTrace
f_SymQueryInlineTrace:
  lea r11,[rip+g_real+1352]
  jmp forward_common
.globl f_SymRefreshModuleList
f_SymRefreshModuleList:
  lea r11,[rip+g_real+1360]
  jmp forward_common
.globl f_SymRegisterCallback
f_SymRegisterCallback:
  lea r11,[rip+g_real+1368]
  jmp forward_common
.globl f_SymRegisterCallback64
f_SymRegisterCallback64:
  lea r11,[rip+g_real+1376]
  jmp forward_common
.globl f_SymRegisterCallbackW64
f_SymRegisterCallbackW64:
  lea r11,[rip+g_real+1384]
  jmp forward_common
.globl f_SymRegisterFunctionEntryCallback
f_SymRegisterFunctionEntryCallback:
  lea r11,[rip+g_real+1392]
  jmp forward_common
.globl f_SymRegisterFunctionEntryCallback64
f_SymRegisterFunctionEntryCallback64:
  lea r11,[rip+g_real+1400]
  jmp forward_common
.globl f_SymSearch
f_SymSearch:
  lea r11,[rip+g_real+1408]
  jmp forward_common
.globl f_SymSearchW
f_SymSearchW:
  lea r11,[rip+g_real+1416]
  jmp forward_common
.globl f_SymSetContext
f_SymSetContext:
  lea r11,[rip+g_real+1424]
  jmp forward_common
.globl f_SymSetHomeDirectory
f_SymSetHomeDirectory:
  lea r11,[rip+g_real+1432]
  jmp forward_common
.globl f_SymSetHomeDirectoryW
f_SymSetHomeDirectoryW:
  lea r11,[rip+g_real+1440]
  jmp forward_common
.globl f_SymSetOptions
f_SymSetOptions:
  lea r11,[rip+g_real+1448]
  jmp forward_common
.globl f_SymSetParentWindow
f_SymSetParentWindow:
  lea r11,[rip+g_real+1456]
  jmp forward_common
.globl f_SymSetScopeFromAddr
f_SymSetScopeFromAddr:
  lea r11,[rip+g_real+1464]
  jmp forward_common
.globl f_SymSetScopeFromIndex
f_SymSetScopeFromIndex:
  lea r11,[rip+g_real+1472]
  jmp forward_common
.globl f_SymSetScopeFromInlineContext
f_SymSetScopeFromInlineContext:
  lea r11,[rip+g_real+1480]
  jmp forward_common
.globl f_SymSetSearchPath
f_SymSetSearchPath:
  lea r11,[rip+g_real+1488]
  jmp forward_common
.globl f_SymSetSearchPathW
f_SymSetSearchPathW:
  lea r11,[rip+g_real+1496]
  jmp forward_common
.globl f_SymSrvDeltaName
f_SymSrvDeltaName:
  lea r11,[rip+g_real+1504]
  jmp forward_common
.globl f_SymSrvDeltaNameW
f_SymSrvDeltaNameW:
  lea r11,[rip+g_real+1512]
  jmp forward_common
.globl f_SymSrvGetFileIndexInfo
f_SymSrvGetFileIndexInfo:
  lea r11,[rip+g_real+1520]
  jmp forward_common
.globl f_SymSrvGetFileIndexInfoW
f_SymSrvGetFileIndexInfoW:
  lea r11,[rip+g_real+1528]
  jmp forward_common
.globl f_SymSrvGetFileIndexString
f_SymSrvGetFileIndexString:
  lea r11,[rip+g_real+1536]
  jmp forward_common
.globl f_SymSrvGetFileIndexStringW
f_SymSrvGetFileIndexStringW:
  lea r11,[rip+g_real+1544]
  jmp forward_common
.globl f_SymSrvGetFileIndexes
f_SymSrvGetFileIndexes:
  lea r11,[rip+g_real+1552]
  jmp forward_common
.globl f_SymSrvGetFileIndexesW
f_SymSrvGetFileIndexesW:
  lea r11,[rip+g_real+1560]
  jmp forward_common
.globl f_SymSrvGetSupplement
f_SymSrvGetSupplement:
  lea r11,[rip+g_real+1568]
  jmp forward_common
.globl f_SymSrvGetSupplementW
f_SymSrvGetSupplementW:
  lea r11,[rip+g_real+1576]
  jmp forward_common
.globl f_SymSrvIsStore
f_SymSrvIsStore:
  lea r11,[rip+g_real+1584]
  jmp forward_common
.globl f_SymSrvIsStoreW
f_SymSrvIsStoreW:
  lea r11,[rip+g_real+1592]
  jmp forward_common
.globl f_SymSrvStoreFile
f_SymSrvStoreFile:
  lea r11,[rip+g_real+1600]
  jmp forward_common
.globl f_SymSrvStoreFileW
f_SymSrvStoreFileW:
  lea r11,[rip+g_real+1608]
  jmp forward_common
.globl f_SymSrvStoreSupplement
f_SymSrvStoreSupplement:
  lea r11,[rip+g_real+1616]
  jmp forward_common
.globl f_SymSrvStoreSupplementW
f_SymSrvStoreSupplementW:
  lea r11,[rip+g_real+1624]
  jmp forward_common
.globl f_SymUnDName
f_SymUnDName:
  lea r11,[rip+g_real+1632]
  jmp forward_common
.globl f_SymUnDName64
f_SymUnDName64:
  lea r11,[rip+g_real+1640]
  jmp forward_common
.globl f_SymUnloadModule
f_SymUnloadModule:
  lea r11,[rip+g_real+1648]
  jmp forward_common
.globl f_SymUnloadModule64
f_SymUnloadModule64:
  lea r11,[rip+g_real+1656]
  jmp forward_common
.globl f_UnDecorateSymbolName
f_UnDecorateSymbolName:
  lea r11,[rip+g_real+1664]
  jmp forward_common
.globl f_UnDecorateSymbolNameW
f_UnDecorateSymbolNameW:
  lea r11,[rip+g_real+1672]
  jmp forward_common
.globl f_UnmapDebugInformation
f_UnmapDebugInformation:
  lea r11,[rip+g_real+1680]
  jmp forward_common
.globl f_WinDbgExtensionDllInit
f_WinDbgExtensionDllInit:
  lea r11,[rip+g_real+1688]
  jmp forward_common
.globl f_block
f_block:
  lea r11,[rip+g_real+1696]
  jmp forward_common
.globl f_chksym
f_chksym:
  lea r11,[rip+g_real+1704]
  jmp forward_common
.globl f_dbghelp
f_dbghelp:
  lea r11,[rip+g_real+1712]
  jmp forward_common
.globl f_dh
f_dh:
  lea r11,[rip+g_real+1720]
  jmp forward_common
.globl f_fptr
f_fptr:
  lea r11,[rip+g_real+1728]
  jmp forward_common
.globl f_homedir
f_homedir:
  lea r11,[rip+g_real+1736]
  jmp forward_common
.globl f_inlinedbg
f_inlinedbg:
  lea r11,[rip+g_real+1744]
  jmp forward_common
.globl f_itoldyouso
f_itoldyouso:
  lea r11,[rip+g_real+1752]
  jmp forward_common
.globl f_lmi
f_lmi:
  lea r11,[rip+g_real+1760]
  jmp forward_common
.globl f_lminfo
f_lminfo:
  lea r11,[rip+g_real+1768]
  jmp forward_common
.globl f_omap
f_omap:
  lea r11,[rip+g_real+1776]
  jmp forward_common
.globl f_optdbgdump
f_optdbgdump:
  lea r11,[rip+g_real+1784]
  jmp forward_common
.globl f_optdbgdumpaddr
f_optdbgdumpaddr:
  lea r11,[rip+g_real+1792]
  jmp forward_common
.globl f_srcfiles
f_srcfiles:
  lea r11,[rip+g_real+1800]
  jmp forward_common
.globl f_stack_force_ebp
f_stack_force_ebp:
  lea r11,[rip+g_real+1808]
  jmp forward_common
.globl f_stackdbg
f_stackdbg:
  lea r11,[rip+g_real+1816]
  jmp forward_common
.globl f_sym
f_sym:
  lea r11,[rip+g_real+1824]
  jmp forward_common
.globl f_symsrv
f_symsrv:
  lea r11,[rip+g_real+1832]
  jmp forward_common
.globl f_vc7fpo
f_vc7fpo:
  lea r11,[rip+g_real+1840]
  jmp forward_common
forward_common:
  mov rax,[r11]
  test rax,rax
  jz 1f
  jmp rax
1:
  push rcx
  push rdx
  push r8
  push r9
  push r11
  sub rsp,32
  call load_real
  add rsp,32
  pop r11
  pop r9
  pop r8
  pop rdx
  pop rcx
  mov rax,[r11]
  jmp rax
