package;
import haxe.io.Path;
#if sys
import sys.FileSystem;
import sys.io.File;
import sys.thread.Thread;
#end
class Toolchain {
 public static function root():String {
  var app=Sys.getEnv("APPDATA"); if(app==null||app=="") app=Sys.getCwd();
  return Path.join([app,"HaxeStudio","toolchain"]);
 }
 public static function stateRoot():String return Path.directory(root());
 public static function bundledRoot():String {
  #if sys
  return Path.join([Path.directory(Sys.programPath()),"payload"]);
  #else
  return "payload";
  #end
 }
 public static function statusPath():String return Path.join([stateRoot(),"install-status.txt"]);
 public static function resultPath():String return Path.join([stateRoot(),"install-result.txt"]);
 public static function isInstalled():Bool {
  #if sys
  return FileSystem.exists(Path.join([root(),"haxe.exe"])) && FileSystem.exists(Path.join([root(),"haxelib.exe"])) && FileSystem.exists(Path.join([root(),"setup.complete"]));
  #else
  return false;
  #end
 }
 public static function componentBytes(name:String):Float {
  #if sys
  var f=Path.join([bundledRoot(),"sizes.txt"]);
  if(!FileSystem.exists(f)) return 0;
  for(line in File.getContent(f).split("\n")) {
   var p=StringTools.trim(line).split("="); if(p.length==2 && p[0]==name) return Std.parseFloat(p[1]);
  }
  #end
  return 0;
 }
 public static function formatSize(b:Float):String {
  if(b<=0||Math.isNaN(b)) return "indisponível";
  if(b>=1073741824) return Std.string(Math.round(b/107374182.4)/10)+" GB";
  return Std.string(Math.round(b/1048576))+" MB";
 }
 public static function availableDisk():String {
  #if sys
  try {
   var drive=root().substr(0,1);
   var p=new sys.io.Process("powershell",["-NoProfile","-Command","(Get-PSDrive -Name '"+drive+"').Free"]);
   var s=StringTools.trim(p.stdout.readAll().toString()); p.close();
   var n=Std.parseFloat(s); if(!Math.isNaN(n)) return formatSize(n);
  } catch(_:Dynamic) {}
  #end
  return "não disponível";
 }
 public static function startInstall(lime:Bool,openfl:Bool,flixel:Bool):Void {
  #if sys
  if(flixel) { openfl=true; lime=true; } if(openfl) lime=true;
  if(FileSystem.exists(resultPath())) FileSystem.deleteFile(resultPath());
  writeStatus("Preparando instalação offline...");
  Thread.create(function(){ var result=installSelected(lime,openfl,flixel); try File.saveContent(resultPath(),result) catch(_:Dynamic){}; });
  #end
 }
 public static function hasPayload():Bool {
  #if sys
  return FileSystem.exists(Path.join([bundledRoot(),"haxe","haxe.exe"]));
  #else
  return false;
  #end
 }
 private static inline var NEKO_URL="https://github.com/HaxeFoundation/neko/releases/download/v2-4-0/neko-2.4.0-win64.zip";
 private static inline var HAXE_URL="https://github.com/HaxeFoundation/haxe/releases/download/4.3.7/haxe-4.3.7-win64.zip";
 private static function psq(s:String):String return "'"+StringTools.replace(s,"'","''")+"'";
 private static function runPs(script:String):Int {
  #if sys
  var f=Path.join([stateRoot(),"step.ps1"]);
  var out=new haxe.io.BytesOutput();
  out.writeByte(0xEF); out.writeByte(0xBB); out.writeByte(0xBF);
  out.writeString(script);
  File.saveBytes(f,out.getBytes());
  var code=Sys.command("powershell",["-NoProfile","-ExecutionPolicy","Bypass","-File",f]);
  try FileSystem.deleteFile(f) catch(_:Dynamic){}
  return code;
  #else
  return -1;
  #end
 }
 private static function checkHaxelib(dst:String,local:String):String {
  #if sys
  var hl=Path.join([dst,"haxelib.exe"]);
  var code=Sys.command(hl,["setup",local]);
  if(code==0) return null;
  var hx=Sys.command(Path.join([dst,"haxe.exe"]),["-version"]);
  var neko=FileSystem.exists(Path.join([dst,"neko.dll"]));
  var names:Array<String>=[];
  try {
   for(e in FileSystem.readDirectory(dst)) {
    var l=e.toLowerCase();
    if(StringTools.endsWith(l,".dll")||StringTools.endsWith(l,".exe")||StringTools.endsWith(l,".ndll")) names.push(e);
   }
  } catch(_:Dynamic) {}
  var report="haxelib.exe setup => "+code+" (0x"+StringTools.hex(code,8)+")\n"
   +"haxe.exe -version => "+hx+" (0x"+StringTools.hex(hx,8)+")\n"
   +"neko.dll presente: "+(neko?"sim":"nao")+"\n"
   +"Pasta: "+dst+"\n"
   +"Arquivos:\n"+names.join("\n");
  try File.saveContent(Path.join([stateRoot(),"diagnostico.txt"]),report) catch(_:Dynamic){}
  var why=(code==-1073741515)?" (0xC0000135: falta uma DLL)":"";
  return "Falha ao iniciar o haxelib.exe: codigo "+code+why+". haxe.exe: "+hx+". neko.dll: "+(neko?"presente":"AUSENTE")+". Detalhes em diagnostico.txt (pasta HaxeStudio no AppData).";
  #else
  return "Instalação disponível apenas no Windows.";
  #end
 }
 private static function installOnline(lime:Bool,openfl:Bool,flixel:Bool):String {
  #if sys
  var dst=root(); var parent=stateRoot();
  try {
   if(!FileSystem.exists(parent)) FileSystem.createDirectory(parent);
   var tmp=Path.join([parent,"download"]); var zip=Path.join([tmp,"haxe.zip"]); var ext=Path.join([tmp,"extract"]);
   if(FileSystem.exists(dst)) removeTree(dst);
   if(FileSystem.exists(tmp)) removeTree(tmp);
   writeStatus("Baixando o Haxe 4.3.7 da internet...");
   var dl="$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; New-Item -ItemType Directory -Force -Path "+psq(tmp)+" | Out-Null; Invoke-WebRequest -UseBasicParsing -Uri "+psq(HAXE_URL)+" -OutFile "+psq(zip);
   if(runPs(dl)!=0 || !FileSystem.exists(zip)) return "Falha ao baixar o Haxe. Verifique a internet. Se estiver usando Wine/Linux, o PowerShell costuma não funcionar: use o ZIP Offline.";
   writeStatus("Extraindo o Haxe...");
   var ex="$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; Expand-Archive -Path "+psq(zip)+" -DestinationPath "+psq(ext)+" -Force; $h=Get-ChildItem "+psq(ext)+" -Filter haxe.exe -File -Recurse | Select-Object -First 1; if(-not $h){throw 'haxe.exe nao encontrado no download'}; New-Item -ItemType Directory -Force -Path "+psq(dst)+" | Out-Null; Copy-Item (Join-Path $h.DirectoryName '*') "+psq(dst)+" -Recurse -Force; Remove-Item "+psq(tmp)+" -Recurse -Force";
   if(runPs(ex)!=0 || !FileSystem.exists(Path.join([dst,"haxe.exe"]))) return "Falha ao extrair o Haxe baixado. Se estiver usando Wine/Linux, o PowerShell costuma não funcionar: use o ZIP Offline.";
   if(!FileSystem.exists(Path.join([dst,"neko.dll"]))) {
    writeStatus("Baixando o Neko (necessário para o Haxelib)...");
    var nk="$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; New-Item -ItemType Directory -Force -Path "+psq(tmp)+" | Out-Null; Invoke-WebRequest -UseBasicParsing -Uri "+psq(NEKO_URL)+" -OutFile "+psq(Path.join([tmp,"neko.zip"]))+"; Expand-Archive -Path "+psq(Path.join([tmp,"neko.zip"]))+" -DestinationPath "+psq(Path.join([tmp,"neko"]))+" -Force; $n=Get-ChildItem "+psq(Path.join([tmp,"neko"]))+" -Filter neko.dll -File -Recurse | Select-Object -First 1; if(-not $n){throw 'neko.dll nao encontrado'}; Copy-Item (Join-Path $n.DirectoryName '*') "+psq(dst)+" -Recurse -Force; Remove-Item "+psq(tmp)+" -Recurse -Force";
    if(runPs(nk)!=0 || !FileSystem.exists(Path.join([dst,"neko.dll"]))) return "Falha ao baixar o Neko. Se estiver usando Wine/Linux, o PowerShell costuma não funcionar: use o ZIP Offline.";
   }
   var hl=Path.join([dst,"haxelib.exe"]);
   if(!FileSystem.exists(hl)) return "haxelib.exe ausente no download do Haxe.";
   var local=Path.join([dst,"haxelib"]);
   if(!FileSystem.exists(local)) FileSystem.createDirectory(local);
   Sys.putEnv("HAXEPATH",dst); Sys.putEnv("PATH",dst+";"+Sys.getEnv("PATH")); Sys.putEnv("HAXELIB_PATH",local); Sys.putEnv("NEKOPATH",dst);
   var msg=checkHaxelib(dst,local); if(msg!=null) return msg;
   var wanted:Array<Array<String>>=[];
   if(lime) wanted.push(["lime","8.3.2"]);
   if(openfl) wanted.push(["openfl","9.5.2"]);
   if(flixel) wanted.push(["flixel"]);
   for(w in wanted) {
    var ok=false;
    for(attempt in 1...4) {
     writeStatus("Baixando "+w[0]+" (tentativa "+attempt+" de 3)...");
     var args=["install"].concat(w).concat(["--always"]);
     if(Sys.command(hl,args)==0) { ok=true; break; }
    }
    if(!ok) return "Falha ao baixar "+w[0]+". Verifique a internet e tente novamente.";
   }
   var selected=["haxe","haxelib"];
   if(lime) selected.push("lime"); if(openfl) selected.push("openfl"); if(flixel) selected.push("flixel");
   File.saveContent(Path.join([parent,"installed-components.txt"]),selected.join("\n"));
   File.saveContent(Path.join([dst,"setup.complete"]),"online");
   writeStatus("Instalação concluída."); return "OK";
  } catch(e:Dynamic) { return "Erro na instalação online: "+Std.string(e); }
  #else
  return "Instalação disponível apenas no Windows.";
  #end
 }
 private static function installSelected(lime:Bool,openfl:Bool,flixel:Bool):String {
  #if sys
  if(!hasPayload()) return installOnline(lime,openfl,flixel);
  var src=bundledRoot(); var dst=root(); var parent=stateRoot();
  try {
   var h=Path.join([src,"haxe"]); var repo=Path.join([src,"haxelib"]);
   if(!FileSystem.exists(Path.join([h,"haxe.exe"]))) return "Pacote incompleto: payload/haxe/haxe.exe ausente.";
   if(!FileSystem.exists(Path.join([h,"haxelib.exe"]))) return "Pacote incompleto: payload/haxe/haxelib.exe ausente.";
   if(!FileSystem.exists(Path.join([repo,"lime"]))) return "Pacote incompleto: biblioteca Lime ausente no repositório offline.";
   if(!FileSystem.exists(dst)) FileSystem.createDirectory(dst);
   writeStatus("Copiando Haxe e Haxelib...");
   copyTree(h,dst);
   var local=Path.join([dst,"haxelib"]);
   if(FileSystem.exists(local)) removeTree(local);
   FileSystem.createDirectory(local);
   writeStatus("Copiando bibliotecas e dependências incluídas...");
   if(lime || openfl || flixel) copyTree(repo,local);
   Sys.putEnv("HAXEPATH",dst); Sys.putEnv("PATH",dst+";"+Sys.getEnv("PATH")); Sys.putEnv("HAXELIB_PATH",local); Sys.putEnv("NEKOPATH",dst);
   var msg=checkHaxelib(dst,local); if(msg!=null) return msg;
   var selected=["haxe","haxelib"];
   if(lime) selected.push("lime"); if(openfl) selected.push("openfl"); if(flixel) selected.push("flixel");
   File.saveContent(Path.join([parent,"installed-components.txt"]),selected.join("\n"));
   File.saveContent(Path.join([dst,"setup.complete"]),"offline");
   writeStatus("Instalação concluída."); return "OK";
  } catch(e:Dynamic) { return "Erro ao copiar os arquivos locais: "+Std.string(e); }
  #else
  return "Instalação disponível apenas no Windows.";
  #end
 }
 private static function copyTree(src:String,dst:String):Void {
  #if sys
  if(!FileSystem.exists(dst)) FileSystem.createDirectory(dst);
  for(e in FileSystem.readDirectory(src)) { var a=Path.join([src,e]); var b=Path.join([dst,e]); if(FileSystem.isDirectory(a)) copyTree(a,b) else File.copy(a,b); }
  #end
 }
 private static function writeStatus(s:String):Void {
  #if sys
  try File.saveContent(statusPath(),s) catch(_:Dynamic){}
  #end
 }
 public static function command(args:Array<String>):Int {
  #if sys
  if(!isInstalled()) return -1; prepare(); return Sys.command(Path.join([root(),"haxe.exe"]),args);
  #else
  return -1;
  #end
 }
 #if sys
 public static function startLime(args:Array<String>):sys.io.Process {
  if(!isInstalled()) return null;
  prepare();
  return new sys.io.Process(Path.join([root(),"haxelib.exe"]),["run","lime"].concat(args));
 }
 #end
 // true se a biblioteca do haxelib esta instalada (ex.: "hxcpp")
 public static function hasLibrary(name:String):Bool {
  #if sys
  if(!isInstalled()) return false;
  prepare();
  try {
   var p=new sys.io.Process(Path.join([root(),"haxelib.exe"]),["path",name]);
   p.stdout.readAll(); p.stderr.readAll();
   var code=p.exitCode(); p.close();
   return code==0;
  } catch(_:Dynamic) {}
  #end
  return false;
 }
 // true se o Visual Studio com as ferramentas C++ foi encontrado (via vswhere)
 public static function hasMsvc():Bool {
  #if sys
  try {
   var pf=Sys.getEnv("ProgramFiles(x86)"); if(pf==null||pf=="") return false;
   var vw=Path.join([pf,"Microsoft Visual Studio","Installer","vswhere.exe"]);
   if(!FileSystem.exists(vw)) return false;
   var p=new sys.io.Process(vw,["-latest","-products","*","-requires","Microsoft.VisualStudio.Component.VC.Tools.x86.x64","-property","installationPath"]);
   var out=StringTools.trim(p.stdout.readAll().toString()); p.stderr.readAll(); p.exitCode(); p.close();
   return out!="";
  } catch(_:Dynamic) {}
  #end
  return false;
 }
 #if sys
 public static function startHaxelib(args:Array<String>):sys.io.Process {
  if(!isInstalled()) return null;
  prepare();
  return new sys.io.Process(Path.join([root(),"haxelib.exe"]),args);
 }
 #end
 public static function lime(args:Array<String>):Int {
  #if sys
  if(!isInstalled()) return -1; prepare(); return Sys.command(Path.join([root(),"haxelib.exe"]),["run","lime"].concat(args));
  #else
  return -1;
  #end
 }
 #if sys
 static function prepare():Void { var b=root(); Sys.putEnv("HAXEPATH",b); Sys.putEnv("PATH",b+";"+Sys.getEnv("PATH")); Sys.putEnv("HAXELIB_PATH",Path.join([b,"haxelib"])); Sys.putEnv("NEKOPATH",b); }
 static function removeTree(p:String):Void { if(!FileSystem.exists(p)) return; for(e in FileSystem.readDirectory(p)){var c=Path.join([p,e]); if(FileSystem.isDirectory(c)) removeTree(c) else FileSystem.deleteFile(c);} FileSystem.deleteDirectory(p); }
 #end
}