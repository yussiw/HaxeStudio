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
 private static function installSelected(lime:Bool,openfl:Bool,flixel:Bool):String {
  #if sys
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
   Sys.putEnv("HAXEPATH",dst); Sys.putEnv("PATH",dst+";"+Sys.getEnv("PATH")); Sys.putEnv("HAXELIB_PATH",local);
   var code=Sys.command(Path.join([dst,"haxelib.exe"]),["setup",local]);
   if(code!=0) return "Falha ao configurar Haxelib local ("+code+").";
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
 private static function writeStatus(s:String):Void {\n  #if sys\n  try File.saveContent(statusPath(),s) catch(_:Dynamic){}\n  #end\n }
 public static function command(args:Array<String>):Int {
  #if sys
  if(!isInstalled()) return -1; prepare(); return Sys.command(Path.join([root(),"haxe.exe"]),args);
  #else
  return -1;
  #end
 }
 public static function lime(args:Array<String>):Int {
  #if sys
  if(!isInstalled()) return -1; prepare(); return Sys.command(Path.join([root(),"haxelib.exe"]),["run","lime"].concat(args));
  #else
  return -1;
  #end
 }
 #if sys
 static function prepare():Void { var b=root(); Sys.putEnv("HAXEPATH",b); Sys.putEnv("PATH",b+";"+Sys.getEnv("PATH")); Sys.putEnv("HAXELIB_PATH",Path.join([b,"haxelib"])); }
 static function removeTree(p:String):Void { if(!FileSystem.exists(p)) return; for(e in FileSystem.readDirectory(p)){var c=Path.join([p,e]); if(FileSystem.isDirectory(c)) removeTree(c) else FileSystem.deleteFile(c);} FileSystem.deleteDirectory(p); }
 #end
}
