package ui;

import haxe.io.Path;
import Toolchain;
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
    private static inline var SIDEBAR_WIDTH:Float = 280;
    private static inline var HEADER_HEIGHT:Float = 54;
    private static inline var FOOTER_HEIGHT:Float = 30;

    private var background:Shape;
    private var editor:TextField;
    private var readyLabel:TextField;
    private var pathInput:TextField;
    private var nameInput:TextField;
    private var widthValue:Float;
    private var heightValue:Float;
    private var projectRoot:String = "";
    private var activePath:String = "";
    private var openFiles:Array<String> = [];
    private var fileContents:Map<String, String> = new Map();
    private var explorerItems:Array<TextField> = [];
    private var tabItems:Array<TextField> = [];

    public function new(width:Float, height:Float) {
        super();
        widthValue = width;
        heightValue = height;
        background = new Shape();
        addChild(background);
        createInterface();
        layout();
        setStatus("Create or open a Haxe project");
    }

    private function createInterface():Void {
        addLabel("HAXE STUDIO", 18, 15, 18, 0xF0F3F8, true);
        addLabel("FILE     PROJECT     BUILD", 300, 19, 13, 0xAAB4C4);
        addLabel("PROJECT", 18, 76, 11, 0x7F8A9B, true);

        pathInput = createInput("", 18, 100, SIDEBAR_WIDTH - 36, 28);
        nameInput = createInput("Main.hx / folder name", 18, 176, SIDEBAR_WIDTH - 36, 27);

        addButton("OPEN", SIDEBAR_WIDTH - 68, 134, 50, 25, openProject);
        addButton("NEW", 18, 134, 52, 25, createProject);
        addButton("FILE", 78, 210, 50, 24, createFile);
        addButton("FOLDER", 136, 210, 65, 24, createFolder);
        addButton("REFRESH", 209, 210, 58, 24, refreshExplorer);

        addLabel("EXPLORER", 18, 246, 11, 0x7F8A9B, true);

        editor = new TextField();
        editor.type = TextFieldType.INPUT;
        editor.multiline = true;
        editor.wordWrap = false;
        editor.selectable = true;
        editor.background = true;
        editor.backgroundColor = 0x171B22;
        editor.border = false;
        editor.defaultTextFormat = new TextFormat("_typewriter", 16, 0xD7DEE9);
        editor.text = "// Create or open a Haxe project";
        addChild(editor);

        addButton("SAVE", 18, 0, 54, 22, saveActiveFile);
        addButton("BUILD", 82, 0, 62, 22, buildProject);
        addButton("RUN", 154, 0, 54, 22, runProject);
        addButton("INSTALL TOOLS", 216, 0, 105, 22, installToolchain);
        readyLabel = addLabel("Ready", 220, 0, 11, 0x9AA7B8);

        addEventListener(Event.ADDED_TO_STAGE, onAdded);
    }

    private function onAdded(event:Event):Void {
        removeEventListener(Event.ADDED_TO_STAGE, onAdded);
        if (stage != null) stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
    }

    private function createInput(value:String, x:Float, y:Float, width:Float, height:Float):TextField {
        var field = new TextField();
        field.type = TextFieldType.INPUT;
        field.defaultTextFormat = new TextFormat("_sans", 12, 0xE2E8F0);
        field.background = true;
        field.backgroundColor = 0x252C38;
        field.border = false;
        field.text = value;
        field.x = x;
        field.y = y;
        field.width = width;
        field.height = height;
        addChild(field);
        return field;
    }

    private function addLabel(value:String, x:Float, y:Float, size:Int, color:Int, bold:Bool = false):TextField {
        var field = new TextField();
        field.defaultTextFormat = new TextFormat("_sans", size, color, bold);
        field.text = value;
        field.selectable = false;
        field.mouseEnabled = false;
        field.width = 900;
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
        for (item in items) if (item.parent == this) removeChild(item);
        items.resize(0);
    }

    private function createProject():Void {
        #if sys
        var root = StringTools.trim(pathInput.text);
        if (root.length == 0) {
            setStatus("Enter a folder path first");
            return;
        }
        try {
            if (!FileSystem.exists(root)) FileSystem.createDirectory(root);
            if (!FileSystem.isDirectory(root)) {
                setStatus("Project path is not a folder");
                return;
            }
            var source = Path.join([root, "source"]);
            var bin = Path.join([root, "bin"]);
            if (!FileSystem.exists(source)) FileSystem.createDirectory(source);
            if (!FileSystem.exists(bin)) FileSystem.createDirectory(bin);

            var mainPath = Path.join([source, "Main.hx"]);
            if (!FileSystem.exists(mainPath)) {
                File.saveContent(mainPath, "package;\\n\\nimport openfl.display.Sprite;\\nimport openfl.text.TextField;\\n\\nclass Main extends Sprite {\\n    public function new() {\\n        super();\\n        var label = new TextField();\\n        label.text = \\"Hello from HaxeStudio!\\";\\n        label.x = 40;\\n        label.y = 40;\\n        addChild(label);\\n    }\\n}\\n");
            }
            var hxml = Path.join([root, "build.hxml"]);
            var hxml = Path.join([root, "build.hxml"]);
            if (!FileSystem.exists(hxml)) File.saveContent(hxml, "-cp source\\n-main Main\\n-js bin/main.js\\n");
            var projectXml = Path.join([root, "project.xml"]);
            if (!FileSystem.exists(projectXml)) File.saveContent(projectXml, "<?xml version=\\"1.0\\" encoding=\\"utf-8\\"?>\\n<project>\\n  <app title=\\"Haxe Project\\" file=\\"HaxeProject\\" main=\\"Main\\" version=\\"1.0.0\\" />\\n  <window width=\\"1280\\" height=\\"720\\" fps=\\"60\\" />\\n  <source path=\\"source\\" />\\n  <haxelib name=\\"lime\\" />\\n  <haxelib name=\\"openfl\\" />\\n</project>\\n");
            var readme = Path.join([root, "README.md"]);
            pathInput.text = projectRoot;
            openFiles = [];
            fileContents = new Map();
            activePath = "";
            refreshExplorer();
            openFile(mainPath);
            setStatus("Haxe project created");
        } catch (error:Dynamic) {
            setStatus("Could not create project: " + Std.string(error));
        }
        #else
        setStatus("Project creation is unavailable on this target");
        #end
    }

    private function openProject():Void {
        #if sys
        var requested = StringTools.trim(pathInput.text);
        if (requested.length == 0 || !FileSystem.exists(requested) || !FileSystem.isDirectory(requested)) {
            setStatus("Invalid project folder");
            return;
        }
        var root = FileSystem.fullPath(requested);
        if (!FileSystem.exists(Path.join([root, "source"])) && !FileSystem.exists(Path.join([root, "build.hxml"])) && !FileSystem.exists(Path.join([root, "project.xml"]))) {
            setStatus("This folder does not look like a Haxe project");
            return;
        }
        projectRoot = root;
        pathInput.text = projectRoot;
        openFiles = [];
        fileContents = new Map();
        activePath = "";
        editor.text = "// Select a source file";
        refreshExplorer();
        setStatus("Project opened");
        #else
        setStatus("Opening folders is unsupported on this target");
        #end
    }

    private function refreshExplorer():Void {
        clearItems(explorerItems);
        if (projectRoot == "") {
            explorerItems.push(addLabel("No project open", 22, 276, 12, 0xAAB4C4));
            return;
        }
        explorerItems.push(addLabel(Path.removeTrailingSlashes(projectRoot), 18, 276, 11, 0xE2E8F0, true));
        #if sys
        var y:Float = 300;
        addDirectoryItems(projectRoot, 0, y);
        #end
    }

    #if sys
    private function addDirectoryItems(folder:String, depth:Int, y:Float):Float {
        var entries = FileSystem.readDirectory(folder);
        entries.sort(function(a, b) return Reflect.compare(a.toLowerCase(), b.toLowerCase()));
        for (entry in entries) {
            if (entry == "." || entry == ".." || StringTools.startsWith(entry, ".")) continue;
            if (entry == "bin" || entry == "obj" || entry == ".haxelib") continue;
            if (y > heightValue - 55) return y;
            var fullPath = Path.join([folder, entry]);
            var isDir = FileSystem.isDirectory(fullPath);
            var item = addLabel((isDir ? "▸  " : "    ") + entry, 22 + depth * 13, y, 12, isDir ? 0xD7B77A : 0xAAB4C4);
            item.mouseEnabled = true;
            item.addEventListener(MouseEvent.CLICK, function(_) {
                if (isDir) {
                    var nextY = y + 23;
                    addDirectoryItems(fullPath, depth + 1, nextY);
                } else {
                    openFile(fullPath);
                }
            });
            explorerItems.push(item);
            y += 23;
        }
        return y;
    }
    #end

    private function createFile():Void {
        #if sys
        if (!requireProject()) return;
        var name = StringTools.trim(nameInput.text);
        if (name == "" || name.indexOf("/") != -1 || name.indexOf("\\") != -1) {
            setStatus("Enter a valid file name");
            return;
        }
        var path = Path.join([projectRoot, "source", name]);
        if (FileSystem.exists(path)) {
            setStatus("File already exists");
            return;
        }
        try {
            File.saveContent(path, "");
            refreshExplorer();
            openFile(path);
            setStatus("File created");
        } catch (error:Dynamic) {
            setStatus("Could not create file");
        }
        #end
    }

    private function createFolder():Void {
        #if sys
        if (!requireProject()) return;
        var name = StringTools.trim(nameInput.text);
        if (name == "" || name.indexOf("/") != -1 || name.indexOf("\\") != -1) {
            setStatus("Enter a valid folder name");
            return;
        }
        var path = Path.join([projectRoot, "source", name]);
        if (FileSystem.exists(path)) {
            setStatus("Folder already exists");
            return;
        }
        try {
            FileSystem.createDirectory(path);
            refreshExplorer();
            setStatus("Folder created");
        } catch (error:Dynamic) {
            setStatus("Could not create folder");
        }
        #end
    }

    private function requireProject():Bool {
        if (projectRoot == "") {
            setStatus("Open or create a project first");
            return false;
        }
        return true;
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
            var tab = addLabel(Path.withoutDirectory(path), x, HEADER_HEIGHT + 17, 13, path == activePath ? 0x72B7FF : 0xAAB4C4);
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
        #end
    }

    private function installToolchain():Void {
        setStatus("Installing Haxe, Lime, OpenFL and HaxeFlixel...");
        var result = Toolchain.install();
        setStatus(result);
    }

    private function buildProject():Void {
        #if sys
        if (!requireProject()) return;
        if (!Toolchain.isInstalled()) {
            setStatus("Install the Haxe toolchain first");
            return;
        }
        saveActiveFile();
        var previous = Sys.getCwd();
        try {
            Sys.setCwd(projectRoot);
            setStatus("Building Windows application...");
            var result = Toolchain.lime(["build", "windows"]);
            Sys.setCwd(previous);
            setStatus(result == 0 ? "Windows build successful" : "Build failed (" + result + ")");
        } catch (error:Dynamic) {
            Sys.setCwd(previous);
            setStatus("Build error: " + Std.string(error));
        }
        #else
        setStatus("Build is unavailable on this target");
        #end
    }

    private function runProject():Void {
        #if sys
        if (!requireProject()) return;
        if (!Toolchain.isInstalled()) {
            setStatus("Install the Haxe toolchain first");
            return;
        }
        saveActiveFile();
        var previous = Sys.getCwd();
        try {
            Sys.setCwd(projectRoot);
            setStatus("Launching Windows application...");
            var result = Toolchain.lime(["test", "windows"]);
            Sys.setCwd(previous);
            setStatus(result == 0 ? "Application closed" : "Run failed (" + result + ")");
        } catch (error:Dynamic) {
            Sys.setCwd(previous);
            setStatus("Run error: " + Std.string(error));
        }
        #else
        setStatus("Run is unavailable on this target");
        #end
    }

    private function onKeyDown(event:KeyboardEvent):Void {
        if (event.keyCode == Keyboard.S && (event.ctrlKey || event.commandKey)) {
            saveActiveFile();
            event.preventDefault();
        } else if (event.keyCode == Keyboard.F5) {
            runProject();
            event.preventDefault();
        } else if (event.keyCode == Keyboard.F6) {
            buildProject();
            event.preventDefault();
        }
    }

    private function setStatus(value:String):Void {
        if (readyLabel != null) readyLabel.text = value;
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
        var save = getChildAt(numChildren - 3);
        readyLabel.y = heightValue - FOOTER_HEIGHT + 8;
    }
}
