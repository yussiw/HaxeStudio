package ui;

import Toolchain;
import openfl.display.Shape;
import openfl.display.Bitmap;
import openfl.utils.Assets;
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
    private var widthValue:Float;
    private var heightValue:Float;
    private var background:Shape;
    private var statusLabel:TextField;
    private var installButton:TextField;
    private var limeOption:TextField;
    private var openflOption:TextField;
    private var flixelOption:TextField;
    private var limeSelected:Bool = true;
    private var openflSelected:Bool = true;
    private var flixelSelected:Bool = false;
    private var installing:Bool = false;
    private var poller:Timer;
    private var completed:Void->Void;

    public function new(width:Float, height:Float, onComplete:Void->Void) {
        super();
        widthValue = width;
        heightValue = height;
        completed = onComplete;
        background = new Shape();
        addChild(background);
        draw();
    }

    private function draw():Void {
        background.graphics.clear();
        background.graphics.beginFill(0xF3F3F3);
        background.graphics.drawRect(0, 0, widthValue, heightValue);
        background.graphics.beginFill(0xFFFFFF);
        background.graphics.drawRect(0, 0, widthValue - 230, heightValue);
        background.graphics.beginFill(0xE5E5E5);
        background.graphics.drawRect(widthValue - 230, 0, 230, heightValue);

        addLabel("HaxeStudio Setup", 34, 28, 23, 0x202020, true);
        addLabel("Choose the components you want to install", 36, 66, 13, 0x555555);
        addLabel("Select optional libraries. Haxe and Haxelib are required.", 36, 112, 13, 0x333333, true);

        limeOption = addOption("Lime", "Build tools and project runner", 36, 160, limeSelected);
        openflOption = addOption("OpenFL", "Multimedia application framework", 36, 224, openflSelected);
        flixelOption = addOption("HaxeFlixel", "2D game engine (optional)", 36, 288, flixelSelected);

        limeOption.addEventListener(MouseEvent.CLICK, function(_) toggle("lime"));
        openflOption.addEventListener(MouseEvent.CLICK, function(_) toggle("openfl"));
        flixelOption.addEventListener(MouseEvent.CLICK, function(_) toggle("flixel"));

        statusLabel = addLabel("Haxe 4.3.7 + Haxelib will always be installed.", 36, heightValue - 112, 12, 0x444444);
        installButton = addButton("Install", widthValue - 190, heightValue - 62, 130, 34, beginInstall);

        drawLogo(widthValue - 198, 90);
        addLabel("HAXE", widthValue - 190, 158, 15, 0x333333, true);
        addLabel("HaxeStudio installs its own\ntoolchain in your user folder.\nIt will not replace a system-wide\nHaxe installation.", widthValue - 205, 196, 12, 0x555555);
        addLabel("You can change components\nby rerunning the setup later.", widthValue - 205, 286, 12, 0x555555);
    }

    private function addOption(title:String, description:String, x:Float, y:Float, checked:Bool):TextField {
        var field = new TextField();
        field.defaultTextFormat = new TextFormat("_sans", 14, 0x202020, true);
        field.text = (checked ? "☑" : "☐") + "   " + title + "\n      " + description;
        field.width = 470;
        field.height = 48;
        field.x = x;
        field.y = y;
        field.selectable = false;
        field.mouseEnabled = true;
        addChild(field);
        return field;
    }

    private function addLabel(value:String, x:Float, y:Float, size:Int, color:Int, bold:Bool = false, fieldWidth:Float = 560, fieldHeight:Float = 62):TextField {
        var field = new TextField();
        field.defaultTextFormat = new TextFormat("_sans", size, color, bold);
        field.text = value;
        field.width = fieldWidth;
        field.height = fieldHeight;
        field.x = x;
        field.y = y;
        field.selectable = false;
        field.mouseEnabled = false;
        addChild(field);
        return field;
    }

    private function addButton(value:String, x:Float, y:Float, w:Float, h:Float, action:Void->Void):TextField {
        var field = new TextField();
        field.defaultTextFormat = new TextFormat("_sans", 13, 0xFFFFFF, true);
        field.text = value;
        field.background = true;
        field.backgroundColor = 0x1769AA;
        field.width = w;
        field.height = h;
        field.x = x;
        field.y = y;
        field.selectable = false;
        field.mouseEnabled = true;
        field.addEventListener(MouseEvent.CLICK, function(_) action());
        addChild(field);
        return field;
    }

    private function drawLogo(x:Float, y:Float):Void {
        var mark = new Shape();
        mark.graphics.beginFill(0xF28C28);
        mark.graphics.moveTo(x + 36, y);
        mark.graphics.lineTo(x + 72, y + 20);
        mark.graphics.lineTo(x + 72, y + 60);
        mark.graphics.lineTo(x + 36, y + 80);
        mark.graphics.lineTo(x, y + 60);
        mark.graphics.lineTo(x, y + 20);
        mark.graphics.lineTo(x + 36, y);
        mark.graphics.endFill();
        mark.graphics.beginFill(0xFFFFFF);
        mark.graphics.drawRect(x + 17, y + 20, 10, 40);
        mark.graphics.drawRect(x + 45, y + 20, 10, 40);
        mark.graphics.drawRect(x + 27, y + 35, 18, 10);
        mark.graphics.endFill();
        addChild(mark);
    }

    private function toggle(which:String):Void {
        if (installing) return;
        if (which == "lime") limeSelected = !limeSelected;
        if (which == "openfl") openflSelected = !openflSelected;
        if (which == "flixel") flixelSelected = !flixelSelected;
        limeOption.text = (limeSelected ? "☑" : "☐") + "   Lime\n      Build tools and project runner";
        openflOption.text = (openflSelected ? "☑" : "☐") + "   OpenFL\n      Multimedia application framework";
        flixelOption.text = (flixelSelected ? "☑" : "☐") + "   HaxeFlixel\n      2D game engine (optional)";
    }

    private function beginInstall():Void {
        if (installing) return;
        installing = true;
        installButton.text = "Installing...";
        installButton.backgroundColor = 0x777777;
        statusLabel.text = "Preparing download...";
        Toolchain.startInstall(limeSelected, openflSelected, flixelSelected);
        poller = new Timer(400);
        poller.run = pollInstall;
    }

    private function pollInstall():Void {
        #if sys
        try {
            if (FileSystem.exists(Toolchain.statusPath())) statusLabel.text = File.getContent(Toolchain.statusPath());
            if (FileSystem.exists(Toolchain.resultPath())) {
                poller.stop();
                var result = StringTools.trim(File.getContent(Toolchain.resultPath()));
                if (result == "OK") {
                    statusLabel.text = "Installation complete. Opening HaxeStudio...";
                    Timer.delay(function() completed(), 700);
                } else {
                    installing = false;
                    installButton.text = "Retry";
                    installButton.backgroundColor = 0x1769AA;
                    statusLabel.text = result;
                }
            }
        } catch (error:Dynamic) {
            statusLabel.text = "Could not read installation status: " + Std.string(error);
        }
        #end
    }
}
