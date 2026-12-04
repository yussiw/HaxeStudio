package ui;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;

class Workspace extends Sprite {
    private static inline var SIDEBAR_WIDTH:Float = 220;
    private static inline var HEADER_HEIGHT:Float = 54;
    private static inline var FOOTER_HEIGHT:Float = 28;

    private var background:Shape;
    private var editor:TextField;
    private var widthValue:Float;
    private var heightValue:Float;

    public function new(width:Float, height:Float) {
        super();

        widthValue = width;
        heightValue = height;

        background = new Shape();
        addChild(background);

        createInterface();
        layout();
    }

    private function createInterface():Void {
        addLabel("HAXE STUDIO", 20, 15, 18, 0xF0F3F8, true);
        addLabel("FILE     EDIT     VIEW     PROJECT     BUILD", 260, 19, 13, 0xAAB4C4);
        addLabel("EXPLORER", 20, 76, 11, 0x7F8A9B, true);
        addLabel("HaxeStudio", 20, 112, 14, 0xE2E8F0, true);
        addLabel("  source/", 28, 145, 13, 0xAAB4C4);
        addLabel("    Main.hx", 28, 174, 13, 0x72B7FF);
        addLabel("  project.xml", 28, 203, 13, 0xAAB4C4);
        addLabel("  README.md", 28, 232, 13, 0xAAB4C4);

        addLabel("Main.hx", SIDEBAR_WIDTH + 24, HEADER_HEIGHT + 18, 13, 0xE2E8F0);
        addLabel("HAXE", SIDEBAR_WIDTH + 112, HEADER_HEIGHT + 18, 11, 0x72B7FF);

        editor = new TextField();
        editor.type = TextFieldType.INPUT;
        editor.multiline = true;
        editor.wordWrap = false;
        editor.selectable = true;
        editor.background = true;
        editor.backgroundColor = 0x171B22;
        editor.border = false;
        editor.defaultTextFormat = new TextFormat("_typewriter", 16, 0xD7DEE9);
        editor.text = 'package;\n\nclass Main {\n    public static function main():Void {\n        trace("Hello, Haxe Studio!");\n    }\n}';
        editor.addEventListener(openfl.events.Event.CHANGE, onEditorChange);
        addChild(editor);

        addLabel("Ready", 18, 0, 11, 0x9AA7B8);
        addLabel("Haxe  |  OpenFL  |  Workspace prototype", 0, 0, 11, 0x718096);
    }

    private function onEditorChange(event:openfl.events.Event):Void {
        // The editor is intentionally editable in this first prototype.
    }

    private function addLabel(
        value:String,
        x:Float,
        y:Float,
        size:Int,
        color:Int,
        bold:Bool = false
    ):TextField {
        var field = new TextField();
        field.defaultTextFormat = new TextFormat("_sans", size, color, bold);
        field.text = value;
        field.selectable = false;
        field.mouseEnabled = false;
        field.width = 700;
        field.height = size + 12;
        field.x = x;
        field.y = y;
        addChild(field);
        return field;
    }

    public function resize(width:Float, height:Float):Void {
        widthValue = width;
        heightValue = height;
        layout();
    }

    private function layout():Void {
        background.graphics.clear();
        background.graphics.beginFill(0x111318);
        background.graphics.drawRect(0, 0, widthValue, heightValue);
        background.graphics.beginFill(0x1A1F28);
        background.graphics.drawRect(0, 0, widthValue, HEADER_HEIGHT);
        background.graphics.beginFill(0x171B22);
        background.graphics.drawRect(0, HEADER_HEIGHT, SIDEBAR_WIDTH, heightValue - HEADER_HEIGHT - FOOTER_HEIGHT);
        background.graphics.beginFill(0x252C38);
        background.graphics.drawRect(SIDEBAR_WIDTH, HEADER_HEIGHT, 1, heightValue - HEADER_HEIGHT - FOOTER_HEIGHT);
        background.graphics.beginFill(0x1A1F28);
        background.graphics.drawRect(0, heightValue - FOOTER_HEIGHT, widthValue, FOOTER_HEIGHT);

        editor.x = SIDEBAR_WIDTH + 18;
        editor.y = HEADER_HEIGHT + 54;
        editor.width = Math.max(120, widthValue - SIDEBAR_WIDTH - 36);
        editor.height = Math.max(100, heightValue - HEADER_HEIGHT - FOOTER_HEIGHT - 68);

        // Keep the footer labels anchored to the bottom edge.
        var ready = getChildAt(numChildren - 2);
        var details = getChildAt(numChildren - 1);
        ready.y = heightValue - FOOTER_HEIGHT + 7;
        details.x = Math.max(SIDEBAR_WIDTH + 20, widthValue - 300);
        details.y = heightValue - FOOTER_HEIGHT + 7;
    }
}
