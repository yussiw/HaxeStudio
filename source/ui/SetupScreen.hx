package ui;
import Toolchain;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import haxe.Timer;
#if sys
import sys.FileSystem;
import sys.io.File;
#end
class SetupScreen extends Sprite {
 var w:Float; var h:Float; var status:TextField; var sizes:TextField; var free:TextField; var button:TextField;
 var limeBox:Sprite; var openBox:Sprite; var flixelBox:Sprite;
 var limeText:TextField; var openText:TextField; var flixelText:TextField;
 var limeOn=true; var openOn=true; var flixelOn=false; var busy=false; var timer:Timer; var done:Void->Void;
 public function new(width:Float,height:Float,onComplete:Void->Void){super();w=width;h=height;done=onComplete;draw();refresh();}
 function draw():Void {
  var bg=new Shape(); bg.graphics.beginFill(0xF4F4F4); bg.graphics.drawRect(0,0,w,h); addChild(bg);
  var side=new Shape(); side.graphics.beginFill(0xE8E8E8); side.graphics.drawRect(w-240,0,240,h); addChild(side);
  label("HaxeStudio Setup",34,25,24,0x202020,true,650,34);
  label("Escolha os componentes que deseja instalar.",36,65,14,0x555555,false,650,26);
  label(Toolchain.hasPayload()?"Haxe e Haxelib são obrigatórios e já estão incluídos.":"Haxe e Haxelib são obrigatórios e serão baixados da internet.",36,110,13,0x333333,true,650,26);
  limeBox=check(40,164,limeOn); limeText=label("Lime\nFerramentas de build e execução",70,155,14,0x202020,true,580,48);
  openBox=check(40,228,openOn); openText=label("OpenFL\nFramework multimídia",70,219,14,0x202020,true,580,48);
  flixelBox=check(40,292,flixelOn); flixelText=label("HaxeFlixel\nEngine de jogos 2D",70,283,14,0x202020,true,580,48);
  limeText.mouseEnabled=true; limeBox.addEventListener(MouseEvent.CLICK,function(_)toggle("lime")); limeText.addEventListener(MouseEvent.CLICK,function(_)toggle("lime"));
  openText.mouseEnabled=true; openBox.addEventListener(MouseEvent.CLICK,function(_)toggle("openfl")); openText.addEventListener(MouseEvent.CLICK,function(_)toggle("openfl"));
  flixelText.mouseEnabled=true; flixelBox.addEventListener(MouseEvent.CLICK,function(_)toggle("flixel")); flixelText.addEventListener(MouseEvent.CLICK,function(_)toggle("flixel"));
  sizes=label("",36,365,13,0x222222,true,660,32); free=label("",36,398,12,0x555555,false,660,26);
  status=label(Toolchain.hasPayload()?"Instalação offline: nenhum download será feito.":"Instalação online: é necessária conexão com a internet.",36,h-92,12,0x444444,false,650,45);
  button=makeButton("Instalar",w-190,h-58,150,34,install);
  label("HAXE",w-185,90,30,0xE56B22,true,150,42);
  label(Toolchain.hasPayload()?"Haxe, Haxelib e bibliotecas já vêm neste pacote.\nA instalação não precisa de internet.":"Haxe, Haxelib e bibliotecas serão baixados.\nÉ necessária conexão com a internet.",w-215,185,13,0x555555,false,195,100);
  label("Arquivos isolados na pasta do usuário.\nA instalação global não será alterada.",w-215,320,12,0x555555,false,195,75);
 }
 function check(x:Float,y:Float,on:Bool):Sprite { var s=new Sprite(); s.x=x;s.y=y;s.mouseEnabled=true;paint(s,on);addChild(s);return s; }
 function paint(s:Sprite,on:Bool):Void { s.graphics.clear();s.graphics.lineStyle(1.5,0x666666);s.graphics.beginFill(0xFFFFFF);s.graphics.drawRoundRect(0,0,18,18,3,3);if(on){s.graphics.lineStyle(2.5,0x1769AA);s.graphics.moveTo(3,9);s.graphics.lineTo(7,14);s.graphics.lineTo(15,3);} }
 function label(value:String,x:Float,y:Float,size:Int,color:Int,bold:Bool,width:Float,height:Float):TextField { var t=new TextField();t.defaultTextFormat=new TextFormat("_sans",size,color,bold);t.text=value;t.x=x;t.y=y;t.width=width;t.height=height;t.multiline=true;t.wordWrap=true;t.selectable=false;t.mouseEnabled=false;addChild(t);return t; }
 function makeButton(value:String,x:Float,y:Float,width:Float,height:Float,action:Void->Void):TextField {var t=new TextField();t.defaultTextFormat=new TextFormat("_sans",13,0xFFFFFF,true);t.text=value;t.background=true;t.backgroundColor=0x1769AA;t.x=x;t.y=y;t.width=width;t.height=height;t.selectable=false;t.mouseEnabled=true;t.addEventListener(MouseEvent.CLICK,function(_)action());addChild(t);return t;}
 function toggle(which:String):Void {if(busy)return;if(which=="lime")limeOn=!limeOn;if(which=="openfl")openOn=!openOn;if(which=="flixel")flixelOn=!flixelOn;if(openOn||flixelOn)limeOn=true;if(flixelOn)openOn=true;paint(limeBox,limeOn);paint(openBox,openOn);paint(flixelBox,flixelOn);refresh();}
 function refresh():Void {free.text="Espaço livre no disco: "+Toolchain.availableDisk();if(!Toolchain.hasPayload()){sizes.text="Versão online: o Haxe e as bibliotecas escolhidas serão baixados.";return;}var haxe=Toolchain.componentBytes("haxe");var libs=Toolchain.componentBytes("haxelib");var includeLibs=limeOn||openOn||flixelOn; sizes.text="Espaço necessário: "+Toolchain.formatSize(haxe+(includeLibs?libs:0))+"  (Haxe: "+Toolchain.formatSize(haxe)+"; bibliotecas: "+Toolchain.formatSize(includeLibs?libs:0)+")";free.text="Espaço livre no disco: "+Toolchain.availableDisk();if(haxe<=0||libs<=0){status.text="Pacote offline incompleto: payload não encontrado neste ZIP.";button.mouseEnabled=false;button.backgroundColor=0x888888;}}
 function install():Void {if(busy)return;busy=true;button.text="Instalando...";button.mouseEnabled=false;button.backgroundColor=0x777777;status.text=(Toolchain.hasPayload()?"Copiando componentes do pacote offline...":"Baixando componentes pela internet...");Toolchain.startInstall(limeOn,openOn,flixelOn);timer=new Timer(350);timer.run=poll;}
 function poll():Void {
  #if sys
  try {if(FileSystem.exists(Toolchain.statusPath()))status.text=File.getContent(Toolchain.statusPath());if(FileSystem.exists(Toolchain.resultPath())){timer.stop();var r=StringTools.trim(File.getContent(Toolchain.resultPath()));if(r=="OK"){status.text="Instalação concluída. Abrindo HaxeStudio...";Timer.delay(function()done(),700);}else{busy=false;button.text="Tentar novamente";button.mouseEnabled=true;button.backgroundColor=0x1769AA;status.text=r;}}}catch(e:Dynamic){status.text="Falha ao verificar instalação: "+Std.string(e);}
  #end
 }
}
