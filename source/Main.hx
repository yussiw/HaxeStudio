package;

import openfl.display.Sprite;
import openfl.display.StageAlign;
import openfl.display.StageScaleMode;
import openfl.events.Event;

import ui.Workspace;

class Main extends Sprite {
    private var workspace:Workspace;

    public function new() {
        super();
        addEventListener(Event.ADDED_TO_STAGE, onAdded);
    }

    private function onAdded(event:Event):Void {
        removeEventListener(Event.ADDED_TO_STAGE, onAdded);

        stage.scaleMode = StageScaleMode.NO_SCALE;
        stage.align = StageAlign.TOP_LEFT;

        workspace = new Workspace(stage.stageWidth, stage.stageHeight);
        addChild(workspace);

        stage.addEventListener(Event.RESIZE, onResize);
    }

    private function onResize(event:Event):Void {
        if (workspace != null) {
            workspace.resize(stage.stageWidth, stage.stageHeight);
        }
    }
}
