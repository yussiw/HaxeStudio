package ui;

import haxe.io.Path;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.ui.Keyboard;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class Workspace extends Sprite {
    private static inline var SIDEBAR_WIDTH:Float = 250;
    private static inline var HEADER_HEIGHT:Float = 54;
    private static inline var FOOTER_HEIGHT:Float = 28;

    private var background:Shape;
    private var editor:TextField;
    private var readyLabel:TextField;
    private var detailsLabel:TextField;
    private var pathInput:TextField;
    private var widthValue:Float;
    private var heightValue:Float;
    private var projectRoot:String;
    private var activePath:String = "";
    private var openFiles:Array<String> = [];
    private var fileContents:Map<String, String> = new Map();
    private var explorerItems:Array<TextField> = [];
    private var tabItems:Array<TextField> = [];

    public function new(width:Float, height:Float) {
        super();
        widthValue = width;
        heightValue = height;
        projectRoot = Sys.getCwd();

        background = new Shape();
        addChild(background);
        createInterface();
        refreshExplorer();
        layout();
    }

    private function createInterface():Void {
        addLabel("HAXE STUDIO", 18, 15, 18, 0xF0F3F8, true);
        addLabel("FILE     EDIT     VIEW     PROJECT     BUILD", 270, 19, 13, 0xAAB4C4);
        addLabel("EXPLORER", 18, 76, 11, 0x7F8A9B, true);

        pathInput = new TextField();
        pathInput.type = TextFieldType.INPUT;
        pathInput.defaultTextFormat = new TextFormat("_sans", 12, 0xE2E8F0);
        pathInput.background = true;
        pathInput.backgroundColor = 0x252C38;
        pathInput.border = false;
        pathInput.text = projectRoot;
        pathInput.x = 18;
        pathInput.y = 100;
        pathInput.width = SIDEBAR_WIDTH - 36;
        pathInput.height = 28;
        addChild(pathInput);

        addButton("OPEN", SIDEBAR_WIDTH - 66, 134, 48, 24, openProject);
        addButton("REFRESH", 18, 134, 72, 24, refreshExplorer);

        editor = new TextField();
        editor.type = TextFieldType.INPUT;
        editor.multiline = true;
        editor.wordWrap = false;
        editor.selectable = true;
        editor.background = true;
        editor.backgroundColor = 0x171B22;
        editor.border = false;
        editor.defaultTextFormat = new TextFormat("_typewriter", 16, 0xD7DEE9);
        editor.text = "// Open a file from the Explorer";
        addChild(editor);

        readyLabel = addLabel("Ready", 18, 0, 11, 0x9AA7B8);
        detailsLabel = addLabel("Ctrl+S: Save", 0, 0, 11, 0x718096);
        addButton("SAVE", 18, 0, 54, 22, saveActiveFile);

        if (stage != null) stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
        addEventListener(Event.ADDED_TO_STAGE, onAdded);
    }

    private function onAdded(event:Event):Void {
        removeEventListener(Event.ADDED_TO_STAGE, onAdded);
        if (stage != null) stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
    }

    private function addLabel(value:String, x:Float, y:Float, size:Int, color:Int, bold:Bool = false):TextField {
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

    private function addButton(value:String, x:Float, y:Float, width:Float, height:Float, action:Void->Void):TextField {
        var field = new TextField();
        field.defaultTextFormat = new TextFormat("_sans", 11, 0xE2E8F0, true);
        field.text = value;
        field.background = true;
        field.backgroundColor = 0x303A49;
        field.selectable = false;
        field.width = width;
        field.height = height;
        field.x = x;
        field.y = y;
        field.mouseEnabled = true;
        field.addEventListener(MouseEvent.CLICK, function(_) action());
        addChild(field);
        return field;
    }

    private function clearItems(items:Array<TextField>):Void {
        for (item in items) {
            if (item.parent == this) removeChild(item);
        }
        items.resize(0);
    }

    private function refreshExplorer():Void {
        clearItems(explorerItems);
        var heading = addLabel(Path.withoutTrailingSlashes(projectRoot), 18, 168, 12, 0xE2E8F0, true);
        explorerItems.push(heading);
        #if sys
        if (FileSystem.exists(projectRoot) && FileSystem.isDirectory(projectRoot)) {
            try {
                var entries = FileSystem.readDirectory(projectRoot);
                entries.sort(function(a, b) return Reflect.compare(a.toLowerCase(), b.toLowerCase()));
                var y:Float = 196;
                for (entry in entries) {
                    if (entry == "." || entry == ".." || StringTools.startsWith(entry, ".")) continue;
                    if (y > heightValue - 65) break;
                    var fullPath = Path.join([projectRoot, entry]);
                    var isDir = FileSystem.isDirectory(fullPath);
                    var item = addLabel((isDir ? "▸  " : "    ") + entry, 22, y, 13, isDir ? 0xD7B77A : 0xAAB4C4);
                    item.mouseEnabled = true;
                    item.selectable = false;
                    item.addEventListener(MouseEvent.CLICK, function(_) {
                        if (isDir) {
                            pathInput.text = fullPath;
                            openProject();
                        } else {
                            openFile(fullPath);
                        }
                    });
                    explorerItems.push(item);
                    y += 27;
                }
            } catch (error:Dynamic) {
                setStatus("Cannot read project folder");
            }
        } else {
            setStatus("Folder does not exist");
        }
        #else
        setStatus("File access is unavailable on this target");
        #end
    }

    private function openProject():Void {
        #if sys
        var requested = StringTools.trim(pathInput.text);
        if (requested.length == 0 || !FileSystem.exists(requested) || !FileSystem.isDirectory(requested)) {
            setStatus("Invalid project folder");
            return;
        }
        projectRoot = FileSystem.fullPath(requested);
        pathInput.text = projectRoot;
        openFiles = [];
        fileContents = new Map();
        activePath = "";
        editor.text = "// Open a file from the Explorer";
        refreshExplorer();
        setStatus("Project opened");
        #else
        setStatus("Opening folders is unsupported on this target");
        #end
    }

    private function openFile(path:String):Void {
        #if sys
        try {
            if (activePath != "") fileContents.set(activePath, editor.text);
            if (openFiles.indexOf(path) == -1) openFiles.push(path);
            activePath = path;
            if (!fileContents.exists(path)) fileContents.set(path, File.getContent(path));
            editor.text = fileContents.get(path);
            refreshTabs();
            setStatus("Opened " + Path.withoutDirectory(path));
        } catch (error:Dynamic) {
            setStatus("Could not open file");
        }
        #end
    }

    private function refreshTabs():Void {
        clearItems(tabItems);
        var x:Float = SIDEBAR_WIDTH + 18;
        for (path in openFiles) {
            var name = Path.withoutDirectory(path);
            var tab = addLabel(name, x, HEADER_HEIGHT + 18, 13, path == activePath ? 0x72B7FF : 0xAAB4C4);
            tab.mouseEnabled = true;
            tab.addEventListener(MouseEvent.CLICK, function(_) openFile(path));
            tabItems.push(tab);
            x += tab.textWidth + 35;
        }
    }

    private function saveActiveFile():Void {
        #if sys
        if (activePath == "") {
            setStatus("No file is open");
            return;
        }
        try {
            File.saveContent(activePath, editor.text);
            fileContents.set(activePath, editor.text);
            setStatus("Saved " + Path.withoutDirectory(activePath));
        } catch (error:Dynamic) {
            setStatus("Could not save file");
        }
        #else
        setStatus("Saving is unavailable on this target");
        #end
    }

    private function onKeyDown(event:KeyboardEvent):Void {
        if (event.keyCode == Keyboard.S && (event.ctrlKey || event.commandKey)) {
            saveActiveFile();
            event.preventDefault();
        }
    }

    private function setStatus(value:String):Void {
        readyLabel.text = value;
    }

    public function resize(width:Float, height:Float):Void {
        widthValue = width;
        heightValue = height;
        layout();
        refreshExplorer();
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
        readyLabel.y = heightValue - FOOTER_HEIGHT + 7;
        detailsLabel.x = Math.max(SIDEBAR_WIDTH + 20, widthValue - 180);
        detailsLabel.y = heightValue - FOOTER_HEIGHT + 7;
    }
}
