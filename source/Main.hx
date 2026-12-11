package;

import openfl.display.Sprite;
import openfl.display.StageAlign;
import openfl.display.StageScaleMode;
import openfl.events.Event;

import Toolchain;
import ui.SetupScreen;
import ui.Workspace;

class Main extends Sprite {
    private var workspace:Workspace;
    private var setup:SetupScreen;

    public function new() {
        super();
        addEventListener(Event.ADDED_TO_STAGE, onAdded);
    }

    private function onAdded(event:Event):Void {
        removeEventListener(Event.ADDED_TO_STAGE, onAdded);
        stage.scaleMode = StageScaleMode.NO_SCALE;
        stage.align = StageAlign.TOP_LEFT;
        stage.addEventListener(Event.RESIZE, onResize);
        #if android
        AndroidStorage.setImmersiveMode();
        addEventListener(Event.ACTIVATE, onAndroidActivate);
        #end

        #if android
        openWorkspace();
        #else
        if (Toolchain.isInstalled()) openWorkspace(); else showSetup();
        #end
    }

    #if android
    private function onAndroidActivate(event:Event):Void {
        AndroidStorage.setImmersiveMode();
    }
    #end

    private function showSetup():Void {
        #if !android
        if (stage.window != null) stage.window.maximized = false;
        setup = new SetupScreen(stage.stageWidth, stage.stageHeight, openWorkspace);
        addChild(setup);
        #end
    }

    private function openWorkspace():Void {
        if (setup != null) {
            removeChild(setup);
            setup = null;
        }
        if (workspace == null) {
            workspace = new Workspace(stage.stageWidth, stage.stageHeight);
            addChild(workspace);
        }
        #if !android
        if (stage.window != null) stage.window.maximized = true;
        #end
    }

    private function onResize(event:Event):Void {
        if (workspace != null) workspace.resize(stage.stageWidth, stage.stageHeight);
    }
}
