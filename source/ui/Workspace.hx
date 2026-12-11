package ui;

import haxe.io.Path;
import haxe.Timer;
#if android
import AndroidStorage;
#end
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
import openfl.text.TextFormatAlign;

#if sys
import sys.FileSystem;
import sys.io.File;
import sys.thread.Thread;
import sys.thread.Deque;
import sys.thread.Lock;
#end

private typedef ExplorerRow = {
    var path:String;
    var name:String;
    var depth:Int;
    var isDir:Bool;
}

class Workspace extends Sprite {
    private static inline var SIDEBAR_WIDTH:Float = 280;
    private static inline var HEADER_HEIGHT:Float = 54;
    private static inline var FOOTER_HEIGHT:Float = 30;
    private static inline var TAB_HEIGHT:Float = 26;
    private static inline var ROW_HEIGHT:Float = 22;
    private static inline var EXPLORER_TOP:Float = 286;
    private static inline var OUTPUT_HEIGHT:Float = 170;
    private static inline var MAX_OUTPUT_CHARS:Int = 60000;

    private var background:Shape;
    private var title:TextField;
    private var projectLabel:TextField;
    private var nameLabel:TextField;
    private var explorerLabel:TextField;
    private var pathInput:TextField;
    private var nameInput:TextField;
    private var editor:TextField;
    private var outputTitle:TextField;
    private var output:TextField;
    private var statusLabel:TextField;
    private var hintLabel:TextField;
    private var btnNew:Sprite;
    private var btnOpen:Sprite;
    private var btnFile:Sprite;
    private var btnFolder:Sprite;
    private var btnRefresh:Sprite;
    private var btnSave:Sprite;
    private var btnBuild:Sprite;
    private var btnRun:Sprite;
    private var btnStop:Sprite;
    private var btnOutput:Sprite;

    private var dialog:Sprite = null;
    private var dialogPanel:Shape;
    private var dialogTitle:TextField;
    private var dialogBody:TextField;
    private var dialogOk:Sprite;
    private var dialogCancel:Sprite;

    private var widthValue:Float;
    private var heightValue:Float;
    private var projectRoot:String = "";
    private var activePath:String = "";
    private var openFiles:Array<String> = [];
    private var fileContents:Map<String, String> = new Map();
    private var dirty:Map<String, Bool> = new Map();
    private var expanded:Map<String, Bool> = new Map();
    private var explorerRows:Array<ExplorerRow> = [];
    private var explorerScroll:Int = 0;
    private var explorerItems:Array<TextField> = [];
    private var tabItems:Array<TextField> = [];
    private var outputVisible:Bool = true;
    private var busy:Bool = false;
    private var runMode:String = "";
    private var statusBase:String = "";
    private var startedAt:Float = 0;
    private var lastActivity:Float = 0;
    private var lastStatusSecond:Int = -1;
    private var buildLog:StringBuf = new StringBuf();
    #if sys
    private var messages:Deque<String> = new Deque<String>();
    private var currentProc:sys.io.Process = null;
    #end

    public function new(width:Float, height:Float) {
        super();
        widthValue = width;
        heightValue = height;
        background = new Shape();
        addChild(background);
        createInterface();
        #if android
        outputVisible = false;
        #end
        #if android
        AndroidStorage.requestAccess();
        var storageRoot = AndroidStorage.getStorageRoot();
        var studioRoot = Path.join([storageRoot, ".HaxeStudio"]);
        var projectsRoot = Path.join([studioRoot, "Projects"]);
        try {
            if (!FileSystem.exists(studioRoot)) FileSystem.createDirectory(studioRoot);
            if (!FileSystem.exists(projectsRoot)) FileSystem.createDirectory(projectsRoot);
            var librariesRoot = Path.join([studioRoot, "Libraries"]);
            var settingsRoot = Path.join([studioRoot, "Settings"]);
            if (!FileSystem.exists(librariesRoot)) FileSystem.createDirectory(librariesRoot);
            if (!FileSystem.exists(settingsRoot)) FileSystem.createDirectory(settingsRoot);
        } catch (error:Dynamic) {}
        pathInput.text = projectsRoot;
        #end
        layout();
        refreshExplorer();
        refreshTabs();
        #if android
        if (AndroidStorage.hasStorageAccess()) setStatus("Storage ready - .HaxeStudio/Projects");
        else setStatus("Allow all-files access for HaxeStudio in Android settings");
        #else
        setStatus("Create or open a Haxe project");
        #end
    }

    // ------------------------------------------------------------------
    // Interface
    // ------------------------------------------------------------------

    private function createInterface():Void {
        title = addLabel("HAXE STUDIO", 18, 14, 18, 0xF0F3F8, true, 240);
        projectLabel = addLabel("PROJECT", 18, 0, 11, 0x7F8A9B, true, 200);
        pathInput = createInput("", 28);
        btnNew = addButton("NEW", 70, 26, createProject);
        btnOpen = addButton("OPEN", 70, 26, openProject);
        nameLabel = addLabel("NEW FILE / FOLDER (in source)", 18, 0, 11, 0x7F8A9B, true, 250);
        nameInput = createInput("Main.hx / folder name", 28);
        btnFile = addButton("FILE", 70, 26, createFile);
        btnFolder = addButton("FOLDER", 76, 26, createFolder);
        btnRefresh = addButton("REFRESH", 82, 26, refreshExplorer);
        explorerLabel = addLabel("EXPLORER", 18, 0, 11, 0x7F8A9B, true, 200);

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
        editor.addEventListener(Event.CHANGE, onEditorChange);
        addChild(editor);

        outputTitle = addLabel("OUTPUT", 0, 0, 11, 0x7F8A9B, true, 200);
        output = new TextField();
        output.multiline = true;
        output.wordWrap = true;
        output.selectable = true;
        output.background = true;
        output.backgroundColor = 0x0D1015;
        output.border = false;
        output.defaultTextFormat = new TextFormat("_typewriter", 12, 0xB8C4D6);
        output.text = "";
        addChild(output);

        btnSave = addButton("SAVE", 62, 26, saveActiveFile);
        btnBuild = addButton("BUILD", 70, 26, buildProject);
        btnRun = addButton("RUN", 62, 26, runProject);
        btnStop = addButton("STOP", 62, 26, stopRun);
        btnOutput = addButton("OUTPUT", 76, 26, toggleOutput);

        statusLabel = addLabel("Ready", 18, 0, 11, 0x9AA7B8, false, 400);
        hintLabel = addLabel("F5 Run   F6 Build   Ctrl+S Save", 0, 0, 11, 0x7F8A9B, false, 300);

        addEventListener(Event.ADDED_TO_STAGE, onAdded);
        addEventListener(Event.ENTER_FRAME, onFrame);
        #if android
        addEventListener(Event.ACTIVATE, onAndroidActivate);
        #end
        addEventListener(MouseEvent.MOUSE_WHEEL, onWheel);
    }

    private function onAdded(event:Event):Void {
        removeEventListener(Event.ADDED_TO_STAGE, onAdded);
        if (stage != null) stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
    }

    private function createInput(value:String, height:Float):TextField {
        var field = new TextField();
        field.type = TextFieldType.INPUT;
        field.defaultTextFormat = new TextFormat("_sans", 12, 0xE2E8F0);
        field.background = true;
        field.backgroundColor = 0x252C38;
        field.border = false;
        field.text = value;
        field.height = height;
        addChild(field);
        return field;
    }

    private function addLabel(value:String, x:Float, y:Float, size:Int, color:Int, bold:Bool = false, width:Float = 240):TextField {
        var field = new TextField();
        field.defaultTextFormat = new TextFormat("_sans", size, color, bold);
        field.text = value;
        field.selectable = false;
        field.mouseEnabled = false;
        field.width = width;
        field.height = size + 12;
        field.x = x;
        field.y = y;
        addChild(field);
        return field;
    }

    private function addButton(value:String, width:Float, height:Float, action:Void->Void):Sprite {
        var button = new Sprite();
        var face = new Shape();
        face.graphics.beginFill(0x303A49);
        face.graphics.drawRoundRect(0, 0, width, height, 6, 6);
        face.graphics.endFill();
        button.addChild(face);

        var format = new TextFormat("_sans", 11, 0xE2E8F0, true);
        format.align = TextFormatAlign.CENTER;
        var label = new TextField();
        label.defaultTextFormat = format;
        label.text = value;
        label.selectable = false;
        label.mouseEnabled = false;
        label.width = width;
        label.height = 18;
        label.y = Math.round((height - 16) / 2);
        button.addChild(label);

        button.mouseChildren = false;
        button.buttonMode = true;
        button.addEventListener(MouseEvent.CLICK, function(_) action());
        addChild(button);
        return button;
    }

    private function place(field:TextField, x:Float, y:Float, width:Float, height:Float):Void {
        field.x = x;
        field.y = y;
        field.width = width;
        field.height = height;
    }

    private function layout():Void {
        positionDialog();
        var mobile = false;
        #if android
        mobile = true;
        #else
        mobile = widthValue < 700;
        #end
        var g = background.graphics;
        g.clear();
        g.beginFill(0x111318);
        g.drawRect(0, 0, widthValue, heightValue);
        g.endFill();

        if (mobile) {
            var pad:Float = 12;
            var usable = Math.max(120, widthValue - pad * 2);
            g.beginFill(0x1A1F28);
            g.drawRect(0, 0, widthValue, 48);
            g.endFill();
            g.beginFill(0x1A1F28);
            g.drawRect(0, heightValue - 30, widthValue, 30);
            g.endFill();

            title.x = pad;
            title.y = 12;
            title.width = usable;
            projectLabel.x = pad;
            projectLabel.y = 54;
            place(pathInput, pad, 74, usable, 40);
            var half = (usable - 8) / 2;
            btnNew.x = pad;
            btnNew.y = 120;
            btnNew.scaleX = half / 70;
            btnOpen.x = pad + half + 8;
            btnOpen.y = 120;
            btnOpen.scaleX = half / 70;

            nameLabel.x = pad;
            nameLabel.y = 158;
            place(nameInput, pad, 178, usable, 40);
            btnFile.x = pad;
            btnFile.y = 224;
            btnFile.scaleX = (usable - 16) / 70;
            btnFolder.x = pad + (usable - 16) / 3 + 8;
            btnFolder.y = 224;
            btnFolder.scaleX = ((usable - 16) / 3) / 76;
            btnRefresh.x = pad + 2 * ((usable - 16) / 3 + 8);
            btnRefresh.y = 224;
            btnRefresh.scaleX = ((usable - 16) / 3) / 82;

            explorerLabel.x = pad;
            explorerLabel.y = 260;
            explorerLabel.visible = true;
            var toolbarY:Float = 322;
            var buttonW = (usable - 16) / 3;
            btnSave.x = pad;
            btnSave.y = toolbarY;
            btnSave.scaleX = buttonW / 62;
            btnBuild.x = pad + buttonW + 8;
            btnBuild.y = toolbarY;
            btnBuild.scaleX = buttonW / 70;
            btnRun.x = pad + 2 * (buttonW + 8);
            btnRun.y = toolbarY;
            btnRun.scaleX = buttonW / 62;
            btnStop.x = pad;
            btnStop.y = toolbarY + 34;
            btnStop.scaleX = buttonW / 62;
            btnOutput.x = pad + buttonW + 8;
            btnOutput.y = toolbarY + 34;
            btnOutput.scaleX = buttonW / 76;

            var editorTop:Float = toolbarY + 72;
            var footerY = heightValue - FOOTER_HEIGHT;
            var outH:Float = outputVisible ? Math.min(110, heightValue * 0.16) : 0;
            var editorBottom = footerY - outH - (outputVisible ? 8 : 0);
            place(editor, pad, editorTop, usable, Math.max(100, editorBottom - editorTop));
            outputTitle.visible = outputVisible;
            output.visible = outputVisible;
            if (outputVisible) {
                outputTitle.x = pad;
                outputTitle.y = editorBottom + 2;
                place(output, pad, editorBottom + 20, usable, Math.max(40, footerY - editorBottom - 22));
            }
            place(statusLabel, pad, heightValue - FOOTER_HEIGHT + 6, usable, 20);
            hintLabel.visible = false;
        } else {
            btnNew.scaleX = btnOpen.scaleX = btnFile.scaleX = btnFolder.scaleX = btnRefresh.scaleX = 1;
            btnSave.scaleX = btnBuild.scaleX = btnRun.scaleX = btnStop.scaleX = btnOutput.scaleX = 1;
            hintLabel.visible = true;
            var bodyHeight = heightValue - HEADER_HEIGHT - FOOTER_HEIGHT;
            g.beginFill(0x1A1F28);
            g.drawRect(0, 0, widthValue, HEADER_HEIGHT);
            g.endFill();
            g.beginFill(0x171B22);
            g.drawRect(0, HEADER_HEIGHT, SIDEBAR_WIDTH, bodyHeight);
            g.endFill();
            g.beginFill(0x252C38);
            g.drawRect(SIDEBAR_WIDTH, HEADER_HEIGHT, 1, bodyHeight);
            g.endFill();
            g.beginFill(0x1A1F28);
            g.drawRect(0, heightValue - FOOTER_HEIGHT, widthValue, FOOTER_HEIGHT);
            g.endFill();

            var sx:Float = 18;
            var sw:Float = SIDEBAR_WIDTH - 36;
            title.x = sx;
            title.y = 14;
            projectLabel.x = sx;
            projectLabel.y = HEADER_HEIGHT + 14;
            place(pathInput, sx, HEADER_HEIGHT + 36, sw, 28);
            btnNew.x = sx;
            btnNew.y = HEADER_HEIGHT + 72;
            btnOpen.x = sx + sw - 70;
            btnOpen.y = HEADER_HEIGHT + 72;
            nameLabel.x = sx;
            nameLabel.y = HEADER_HEIGHT + 112;
            place(nameInput, sx, HEADER_HEIGHT + 134, sw, 28);
            btnFile.x = sx;
            btnFile.y = HEADER_HEIGHT + 170;
            btnFolder.x = sx + 78;
            btnFolder.y = HEADER_HEIGHT + 170;
            btnRefresh.x = sx + 162;
            btnRefresh.y = HEADER_HEIGHT + 170;
            explorerLabel.x = sx;
            explorerLabel.y = HEADER_HEIGHT + 210;

            var ex:Float = SIDEBAR_WIDTH + 18;
            btnSave.x = ex;
            btnSave.y = 14;
            btnBuild.x = ex + 70;
            btnBuild.y = 14;
            btnRun.x = ex + 148;
            btnRun.y = 14;
            btnStop.x = ex + 218;
            btnStop.y = 14;
            btnOutput.x = ex + 288;
            btnOutput.y = 14;

            var contentWidth = Math.max(120, widthValue - SIDEBAR_WIDTH - 36);
            var contentBottom = heightValue - FOOTER_HEIGHT - 10;
            var outHeight:Float = outputVisible ? OUTPUT_HEIGHT : 0;
            var editorTop = HEADER_HEIGHT + 8 + TAB_HEIGHT + 6;
            var editorBottom = contentBottom - outHeight - (outputVisible ? 8 : 0);
            place(editor, ex, editorTop, contentWidth, Math.max(100, editorBottom - editorTop));
            outputTitle.visible = outputVisible;
            output.visible = outputVisible;
            if (outputVisible) {
                outputTitle.x = ex;
                outputTitle.y = editorBottom + 6;
                place(output, ex, editorBottom + 26, contentWidth, Math.max(40, contentBottom - editorBottom - 26));
            }
            place(statusLabel, 18, heightValue - FOOTER_HEIGHT + 7, Math.max(100, widthValue - 380), 20);
            place(hintLabel, widthValue - 320, heightValue - FOOTER_HEIGHT + 7, 300, 20);
        }
    }
    public function resize(width:Float, height:Float):Void {
        widthValue = width;
        heightValue = height;
        layout();
        refreshExplorer();
        refreshTabs();
    }

    #if android
    private function onAndroidActivate(event:Event):Void {
        if (!AndroidStorage.hasStorageAccess()) {
            setStatus("Allow all-files access for HaxeStudio in Android settings");
            return;
        }
        var root = Path.join([AndroidStorage.getStorageRoot(), ".HaxeStudio"]);
        var projects = Path.join([root, "Projects"]);
        try {
            if (!FileSystem.exists(root)) FileSystem.createDirectory(root);
            if (!FileSystem.exists(projects)) FileSystem.createDirectory(projects);
            var libraries = Path.join([root, "Libraries"]);
            var settings = Path.join([root, "Settings"]);
            if (!FileSystem.exists(libraries)) FileSystem.createDirectory(libraries);
            if (!FileSystem.exists(settings)) FileSystem.createDirectory(settings);
            if (projectRoot == "") pathInput.text = projects;
            setStatus("Storage ready - .HaxeStudio/Projects");
            refreshExplorer();
        } catch (error:Dynamic) {
            setStatus("Could not initialize .HaxeStudio storage: " + Std.string(error));
        }
    }
    #end
    private function setStatus(value:String):Void {
        if (statusLabel != null) statusLabel.text = value;
    }

    private function toggleOutput():Void {
        outputVisible = !outputVisible;
        layout();
    }

    // ------------------------------------------------------------------
    // Projects
    // ------------------------------------------------------------------

    private function clearItems(items:Array<TextField>):Void {
        for (item in items) if (item.parent == this) removeChild(item);
        items.resize(0);
    }

    private function resetProject(root:String):Void {
        projectRoot = root;
        pathInput.text = root;
        openFiles = [];
        fileContents = new Map();
        dirty = new Map();
        expanded = new Map();
        expanded.set(Path.join([root, "source"]), true);
        activePath = "";
        explorerScroll = 0;
        editor.text = "// Select a source file";
        refreshTabs();
        refreshExplorer();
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
                File.saveContent(mainPath, "package;\n\nimport openfl.display.Sprite;\nimport openfl.text.TextField;\n\nclass Main extends Sprite {\n    public function new() {\n        super();\n        var label = new TextField();\n        label.text = \"Hello from HaxeStudio!\";\n        label.x = 40;\n        label.y = 40;\n        addChild(label);\n    }\n}\n");
            }
            var hxml = Path.join([root, "build.hxml"]);
            if (!FileSystem.exists(hxml)) File.saveContent(hxml, "-cp source\n-main Main\n-js bin/main.js\n");
            var projectXml = Path.join([root, "project.xml"]);
            if (!FileSystem.exists(projectXml)) File.saveContent(projectXml, "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<project>\n  <app title=\"Haxe Project\" file=\"HaxeProject\" main=\"Main\" version=\"1.0.0\" />\n  <window width=\"1280\" height=\"720\" fps=\"60\" />\n  <source path=\"source\" />\n  <haxelib name=\"lime\" />\n  <haxelib name=\"openfl\" />\n</project>\n");
            var readme = Path.join([root, "README.md"]);
            if (!FileSystem.exists(readme)) File.saveContent(readme, "# Haxe Project\n\nOpen this folder in HaxeStudio. Build and run with the Windows target.\n");
            resetProject(FileSystem.fullPath(root));
            openFile(Path.join([projectRoot, "source", "Main.hx"]));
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
        resetProject(root);
        setStatus("Project opened");
        #else
        setStatus("Opening folders is unsupported on this target");
        #end
    }

    private function requireProject():Bool {
        if (projectRoot == "") {
            setStatus("Open or create a project first");
            return false;
        }
        return true;
    }

    // ------------------------------------------------------------------
    // Explorer
    // ------------------------------------------------------------------

    private function rowLabel(value:String, depth:Int, rowIndex:Int, color:Int, bold:Bool):TextField {
        var mobile = widthValue < 700;
        var top = mobile ? 278 : EXPLORER_TOP;
        var left = mobile ? 18 : 18 + depth * 14;
        var available = mobile ? widthValue - 36 - depth * 12 : SIDEBAR_WIDTH - 36 - depth * 14;
        var field = addLabel(value, left, top + rowIndex * (mobile ? 20 : ROW_HEIGHT), 12, color, bold, available);
        field.height = ROW_HEIGHT;
        return field;
    }

    private function refreshExplorer():Void {
        clearItems(explorerItems);
        explorerRows = [];
        if (projectRoot == "") {
            explorerItems.push(rowLabel("No project open", 0, 0, 0xAAB4C4, false));
            return;
        }
        explorerItems.push(rowLabel(Path.withoutDirectory(Path.removeTrailingSlashes(projectRoot)), 0, 0, 0xE2E8F0, true));
        #if sys
        try {
            collectRows(projectRoot, 0);
        } catch (error:Dynamic) {
            setStatus("Could not read the project folder");
        }
        var mobile = widthValue < 700;
        var listTop = mobile ? 278 : EXPLORER_TOP;
        var capacity = mobile ? 1 : Std.int((heightValue - FOOTER_HEIGHT - 8 - listTop) / ROW_HEIGHT) - 1;
        if (capacity < 1) capacity = 1;
        var maxScroll = explorerRows.length - capacity;
        if (maxScroll < 0) maxScroll = 0;
        if (explorerScroll > maxScroll) explorerScroll = maxScroll;
        if (explorerScroll < 0) explorerScroll = 0;
        var last = explorerScroll + capacity;
        if (last > explorerRows.length) last = explorerRows.length;
        for (i in explorerScroll...last) {
            var row = explorerRows[i];
            var rowPath = row.path;
            var rowIsDir = row.isDir;
            var rowOpen = rowIsDir && expanded.exists(rowPath) && expanded.get(rowPath);
            var prefix = rowIsDir ? (rowOpen ? "- " : "+ ") : "  ";
            var color = rowIsDir ? 0xD7B77A : (rowPath == activePath ? 0x72B7FF : 0xAAB4C4);
            var item = rowLabel(prefix + row.name, row.depth, i - explorerScroll + 1, color, false);
            item.mouseEnabled = true;
            item.addEventListener(MouseEvent.CLICK, function(_) {
                if (rowIsDir) toggleFolder(rowPath); else openFile(rowPath);
            });
            explorerItems.push(item);
        }
        #end
    }

    #if sys
    private function collectRows(folder:String, depth:Int):Void {
        var entries = FileSystem.readDirectory(folder);
        entries.sort(function(a, b) {
            var aDir = FileSystem.isDirectory(Path.join([folder, a]));
            var bDir = FileSystem.isDirectory(Path.join([folder, b]));
            if (aDir != bDir) return aDir ? -1 : 1;
            return Reflect.compare(a.toLowerCase(), b.toLowerCase());
        });
        for (entry in entries) {
            if (StringTools.startsWith(entry, ".")) continue;
            if (depth == 0 && (entry == "bin" || entry == "obj" || entry == "export")) continue;
            var fullPath = Path.join([folder, entry]);
            var isDir = FileSystem.isDirectory(fullPath);
            explorerRows.push({path: fullPath, name: entry, depth: depth, isDir: isDir});
            if (isDir && expanded.exists(fullPath) && expanded.get(fullPath)) collectRows(fullPath, depth + 1);
        }
    }
    #end

    private function toggleFolder(path:String):Void {
        var isOpen = expanded.exists(path) && expanded.get(path);
        expanded.set(path, !isOpen);
        refreshExplorer();
    }

    private function onWheel(event:MouseEvent):Void {
        if (mouseX < SIDEBAR_WIDTH && mouseY > HEADER_HEIGHT) {
            explorerScroll += (event.delta < 0 ? 1 : -1);
            refreshExplorer();
        }
    }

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
            expanded.set(Path.join([projectRoot, "source"]), true);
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
            expanded.set(Path.join([projectRoot, "source"]), true);
            refreshExplorer();
            setStatus("Folder created");
        } catch (error:Dynamic) {
            setStatus("Could not create folder");
        }
        #end
    }

    // ------------------------------------------------------------------
    // Files and tabs
    // ------------------------------------------------------------------

    private function isDirty(path:String):Bool {
        return dirty.exists(path) && dirty.get(path);
    }

    private function openFile(path:String):Void {
        #if sys
        try {
            if (activePath != "") fileContents.set(activePath, editor.text);
            if (!fileContents.exists(path)) fileContents.set(path, File.getContent(path));
            if (openFiles.indexOf(path) == -1) openFiles.push(path);
            activePath = path;
            editor.text = fileContents.get(path);
            refreshTabs();
            refreshExplorer();
            setStatus("Opened " + Path.withoutDirectory(path));
        } catch (error:Dynamic) {
            setStatus("Could not open file");
        }
        #end
    }

    private function closeFile(path:String):Void {
        #if sys
        var index = openFiles.indexOf(path);
        if (index == -1) return;
        if (path == activePath) fileContents.set(path, editor.text);
        if (isDirty(path)) {
            try {
                File.saveContent(path, fileContents.get(path));
            } catch (error:Dynamic) {
                setStatus("Could not save " + Path.withoutDirectory(path));
                return;
            }
        }
        openFiles.splice(index, 1);
        fileContents.remove(path);
        dirty.remove(path);
        if (path == activePath) {
            activePath = "";
            if (openFiles.length > 0) {
                openFile(openFiles[Std.int(Math.min(index, openFiles.length - 1))]);
            } else {
                editor.text = "// Select a source file";
                refreshTabs();
                refreshExplorer();
            }
        } else {
            refreshTabs();
        }
        #end
    }

    private function refreshTabs():Void {
        clearItems(tabItems);
        var x:Float = widthValue < 700 ? 12 : SIDEBAR_WIDTH + 18;
        var y:Float = widthValue < 700 ? 370 : HEADER_HEIGHT + 8;
        for (path in openFiles) {
            if (x > widthValue - 120) break;
            var tabPath = path;
            var label = Path.withoutDirectory(tabPath) + (isDirty(tabPath) ? " *" : "");
            var tab = addLabel(label, x, y, 13, tabPath == activePath ? 0x72B7FF : 0xAAB4C4, tabPath == activePath, 200);
            tab.width = tab.textWidth + 8;
            tab.mouseEnabled = true;
            tab.addEventListener(MouseEvent.CLICK, function(_) openFile(tabPath));
            var close = addLabel("x", x + tab.width, y, 13, 0x7F8A9B, false, 18);
            close.mouseEnabled = true;
            close.addEventListener(MouseEvent.CLICK, function(_) closeFile(tabPath));
            tabItems.push(tab);
            tabItems.push(close);
            x += tab.width + 36;
        }
    }

    private function onEditorChange(event:Event):Void {
        if (activePath != "" && !isDirty(activePath)) {
            dirty.set(activePath, true);
            refreshTabs();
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
            dirty.set(activePath, false);
            refreshTabs();
            setStatus("Saved " + Path.withoutDirectory(activePath));
        } catch (error:Dynamic) {
            setStatus("Could not save file");
        }
        #end
    }

    private function saveAll():Void {
        #if sys
        if (activePath != "") fileContents.set(activePath, editor.text);
        for (path in openFiles) {
            if (!isDirty(path)) continue;
            try {
                File.saveContent(path, fileContents.get(path));
                dirty.set(path, false);
            } catch (error:Dynamic) {
                appendOutput("Could not save " + path + ": " + Std.string(error));
            }
        }
        refreshTabs();
        #end
    }

    // ------------------------------------------------------------------
    // Build and run (background, output shown in the Output panel)
    // ------------------------------------------------------------------

    // ------------------------------------------------------------------
    // Pequeno dialogo de confirmacao (ex.: "falta baixar o hxcpp")
    // ------------------------------------------------------------------

    private function showDialog(heading:String, body:String, okLabel:String, onOk:Void->Void):Void {
        closeDialog();
        dialog = new Sprite();
        dialog.graphics.beginFill(0x000000, 0.6);
        dialog.graphics.drawRect(0, 0, widthValue, heightValue);
        dialog.graphics.endFill();

        dialogPanel = new Shape();
        dialog.addChild(dialogPanel);

        dialogTitle = new TextField();
        dialogTitle.defaultTextFormat = new TextFormat("_sans", 16, 0xFFFFFF, true);
        dialogTitle.text = heading;
        dialogTitle.selectable = false;
        dialogTitle.mouseEnabled = false;
        dialog.addChild(dialogTitle);

        dialogBody = new TextField();
        dialogBody.defaultTextFormat = new TextFormat("_sans", 12, 0xCBD5E1, false);
        dialogBody.text = body;
        dialogBody.multiline = true;
        dialogBody.wordWrap = true;
        dialogBody.selectable = false;
        dialogBody.mouseEnabled = false;
        dialog.addChild(dialogBody);

        dialogOk = addButton(okLabel, 210, 30, function() {
            closeDialog();
            onOk();
        });
        dialogCancel = addButton("Cancelar", 100, 30, closeDialog);
        dialog.addChild(dialogOk);
        dialog.addChild(dialogCancel);

        addChild(dialog);
        positionDialog();
    }

    private function positionDialog():Void {
        if (dialog == null) return;
        dialog.graphics.clear();
        dialog.graphics.beginFill(0x000000, 0.6);
        dialog.graphics.drawRect(0, 0, widthValue, heightValue);
        dialog.graphics.endFill();

        var pw = Math.min(560, widthValue - 40);
        var ph:Float = Math.min(heightValue - 40, dialogBody.text.length > 220 ? 430 : 260);
        var px = Math.round((widthValue - pw) / 2);
        var py = Math.round((heightValue - ph) / 2);
        var g = dialogPanel.graphics;
        g.clear();
        g.beginFill(0x1E2530);
        g.lineStyle(1, 0x3A4558);
        g.drawRoundRect(px, py, pw, ph, 10, 10);
        g.endFill();
        place(dialogTitle, px + 20, py + 16, pw - 40, 26);
        place(dialogBody, px + 20, py + 52, pw - 40, ph - 110);
        dialogOk.x = px + 20;
        dialogOk.y = py + ph - 46;
        dialogCancel.x = px + 20 + 210 + 12;
        dialogCancel.y = py + ph - 46;
    }

    private function closeDialog():Void {
        if (dialog == null) return;
        if (dialog.parent != null) dialog.parent.removeChild(dialog);
        dialog = null;
    }

    private function appendOutput(line:String):Void {
        lastActivity = Timer.stamp();
        buildLog.add(line + "\n");
        output.appendText(line + "\n");
        if (output.text.length > MAX_OUTPUT_CHARS) {
            output.text = output.text.substr(output.text.length - Std.int(MAX_OUTPUT_CHARS / 2));
        }
        output.scrollV = output.maxScrollV;
    }

    private function buildProject():Void {
        startLime("build");
    }

    private function runProject():Void {
        #if android
        showDialog(
            "Como abrir a prévia do jogo",
            "AVISO: a prévia Android ainda não está ativa nesta versão. O botão RUN não vai compilar nem abrir o jogo ainda.\n\n"
            + "Quando a integração estiver disponível, o fluxo será:\n"
            + "1. Instale e abra o Termux.\n"
            + "2. No Termux, execute: pkg install haxe git\n"
            + "3. Ative allow-external-apps=true em ~/.termux/termux.properties e reinicie o Termux.\n"
            + "4. Nas configurações do Android, permita ao HaxeStudio executar comandos no Termux.\n"
            + "5. Abra um projeto salvo em uma pasta compartilhada com o Termux.\n"
            + "6. Toque em RUN. O HaxeStudio compilará para HTML5 e abrirá a prévia dentro do app.\n\n"
            + "Importante: não use RUN para gerar APK. Ele será usado para testar a prévia HTML5. BUILD continuará separado.",
            "Entendi",
            function() {
                setStatus("Prévia Android: integração ainda em desenvolvimento");
                appendOutput("RUN Android: prévia HTML5 ainda não disponível nesta versão.");
            }
        );
        #else
        startLime("run");
        #end
    }

    #if sys
    private static function pump(input:haxe.io.Input, queue:Deque<String>):Void {
        try {
            while (true) queue.add(input.readLine());
        } catch (e:haxe.io.Eof) {
        } catch (e:Dynamic) {
        }
    }
    #end

    #if sys
    private function runProcess(proc:sys.io.Process, queue:Deque<String>):Int {
        if (proc == null) {
            queue.add("Could not start the process.");
            return -1;
        }
        currentProc = proc;
        try {
            proc.stdin.close();
        } catch (e:Dynamic) {
        }
        var errorDone = new Lock();
        var errorInput = proc.stderr;
        Thread.create(function() {
            pump(errorInput, queue);
            errorDone.release();
        });
        pump(proc.stdout, queue);
        errorDone.wait();
        var code = proc.exitCode();
        proc.close();
        currentProc = null;
        return code;
    }

    #end

    private function startLime(mode:String):Void {
        #if android
        setStatus("Android build and run support is not available yet");
        #elseif sys
        if (busy) {
            setStatus("Already running - press STOP or wait (see Output)");
            return;
        }
        if (!requireProject()) return;
        if (!Toolchain.isInstalled()) {
            setStatus("Install the Haxe toolchain first");
            return;
        }
        if (mode == "build" && !Toolchain.hasLibrary("hxcpp")) {
            var body = "Para compilar o .exe do Windows (BUILD) falta baixar:\n\n"
                + "   - hxcpp: compilador C++ do Haxe (instalado pelo haxelib, precisa de internet)\n";
            if (!Toolchain.hasMsvc()) {
                body += "\nAtencao: o Visual Studio Build Tools (carga \"Desenvolvimento para desktop com C++\") tambem e necessario e nao foi encontrado. Ele precisa ser instalado a parte.\n";
            }
            body += "\nO RUN (Neko) funciona sem nada disso.";
            showDialog("Falta instalar o hxcpp", body, "Baixar hxcpp e compilar", function() startLime("install"));
            return;
        }
        saveAll();
        busy = true;
        runMode = mode;
        output.text = "";
        buildLog = new StringBuf();
        if (!outputVisible) {
            outputVisible = true;
            layout();
        }
        var root = projectRoot;
        var queue = messages;
        startedAt = Timer.stamp();
        lastActivity = startedAt;
        lastStatusSecond = -1;
        var args = switch (mode) {
            case "run": ["test", "windows", "-neko"];
            case "install": ["install", "hxcpp", "--always"];
            default: ["build", "windows"];
        };
        statusBase = switch (mode) {
            case "run": "Running (Neko)...";
            case "install": "Downloading hxcpp...";
            default: "Building (native)...";
        };
        appendOutput("> " + (mode == "install" ? "haxelib " : "lime ") + args.join(" ") + "   [" + root + "]");
        if (mode == "build" && !Toolchain.hasMsvc()) {
            appendOutput("Aviso: Visual Studio Build Tools (C++) nao encontrado. Se o build falhar, instale-o com a carga 'Desenvolvimento para desktop com C++'.");
        }
        setStatus(statusBase);
        Thread.create(function() {
            var code = -1;
            try {
                var previous = Sys.getCwd();
                Sys.setCwd(root);
                var proc = (mode == "install") ? Toolchain.startHaxelib(args) : Toolchain.startLime(args);
                Sys.setCwd(previous);
                code = runProcess(proc, queue);
            } catch (error:Dynamic) {
                queue.add("Error: " + Std.string(error));
            }
            queue.add("@@DONE@@" + code);
        });
        #else
        setStatus("Build and run are unavailable on this target");
        #end
    }

    private function stopRun():Void {
        #if sys
        var proc = currentProc;
        if (!busy || proc == null) {
            setStatus("Nothing is running");
            return;
        }
        appendOutput("--- Stopping ---");
        Thread.create(function() {
            try {
                Sys.command("taskkill", ["/PID", Std.string(proc.getPid()), "/T", "/F"]);
            } catch (e:Dynamic) {
            }
            try {
                proc.kill();
            } catch (e:Dynamic) {
            }
        });
        #end
    }

    private function finishRun(code:Int):Void {
        busy = false;
        var ok = (code == 0);
        appendOutput(ok ? "--- Finished (exit 0) ---" : "--- Failed (exit " + code + ") ---");
        if (runMode == "install") {
            setStatus(ok ? "hxcpp installed" : "hxcpp install failed (" + code + ")");
        } else if (runMode == "run") {
            setStatus(ok ? "Application closed" : "Run failed (" + code + ")");
        } else {
            setStatus(ok ? "Windows build successful" : "Build failed (" + code + ")");
        }
        #if sys
        try {
            var bin = Path.join([projectRoot, "bin"]);
            if (!FileSystem.exists(bin)) FileSystem.createDirectory(bin);
            File.saveContent(Path.join([bin, "build.log"]), buildLog.toString());
        } catch (error:Dynamic) {
        }
        #end
        if (runMode == "install" && ok) buildProject(); // continua o BUILD depois de instalar
    }

    private function onFrame(event:Event):Void {
        #if sys
        var count = 0;
        while (count < 300) {
            var line = messages.pop(false);
            if (line == null) break;
            count++;
            if (StringTools.startsWith(line, "@@DONE@@")) {
                var parsed = Std.parseInt(line.substr(8));
                finishRun(parsed == null ? -1 : parsed);
            } else {
                appendOutput(line);
            }
        }
        if (busy) {
            var now = Timer.stamp();
            var elapsed = Std.int(now - startedAt);
            if (elapsed != lastStatusSecond) {
                lastStatusSecond = elapsed;
                setStatus(statusBase + " " + elapsed + "s");
            }
            if (now - lastActivity >= 20) {
                appendOutput("... still running (" + elapsed + "s, no new output)");
            }
        }
        #end
    }

    private function onKeyDown(event:KeyboardEvent):Void {
        if (dialog != null) {
            if (event.keyCode == Keyboard.ESCAPE) closeDialog();
            return;
        }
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
}