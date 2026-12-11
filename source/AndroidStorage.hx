#if android
import lime.system.JNI;

class AndroidStorage {
    private static var getRootNative = JNI.createStaticMethod("org.haxe.extension.HaxeStudioStorage", "getStorageRoot", "()Ljava/lang/String;");
    private static var hasAccessNative = JNI.createStaticMethod("org.haxe.extension.HaxeStudioStorage", "hasStorageAccess", "()Z");
    private static var requestAccessNative = JNI.createStaticMethod("org.haxe.extension.HaxeStudioStorage", "requestAccess", "()V");
    private static var immersiveNative = JNI.createStaticMethod("org.haxe.extension.HaxeStudioStorage", "setImmersiveMode", "()V");

    public static function getStorageRoot():String return getRootNative();
    public static function hasStorageAccess():Bool return hasAccessNative();
    public static function requestAccess():Void requestAccessNative();
    public static function setImmersiveMode():Void immersiveNative();
}
#end
