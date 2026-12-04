package;

import haxe.io.Path;

#if sys
import sys.FileSystem;
#end

class Toolchain {
    public static function root():String {
        var appData = Sys.getEnv("APPDATA");
        if (appData == null || appData == "") appData = Sys.getCwd();
        return Path.join([appData, "HaxeStudio", "toolchain"]);
    }

    public static function isInstalled():Bool {
        #if sys
        return FileSystem.exists(Path.join([root(), "haxe.exe"])) && FileSystem.exists(Path.join([root(), "haxelib.exe"]));
        #else
        return false;
        #end
    }

    public static function install():String {
        #if sys
        var base = root();
        var appRoot = Path.directory(base);
        var archive = Path.join([base, "haxe-4.3.7-win64.zip"]);
        var temp = Path.join([base, "extract"]);
        try {
            if (!FileSystem.exists(appRoot)) FileSystem.createDirectory(appRoot);
            if (!FileSystem.exists(base)) FileSystem.createDirectory(base);
            if (FileSystem.exists(temp)) removeTree(temp);
            FileSystem.createDirectory(temp);

            var url = "https://github.com/HaxeFoundation/haxe/releases/download/4.3.7/haxe-4.3.7-win64.zip";
            var ps = "$ErrorActionPreference='Stop'; Invoke-WebRequest -Uri '" + url + "' -OutFile '" + archive + "'; Expand-Archive -LiteralPath '" + archive + "' -DestinationPath '" + temp + "' -Force; $h=Get-ChildItem -Path '" + temp + "' -Filter haxe.exe -Recurse | Select-Object -First 1; if(-not $h){throw 'haxe.exe not found in archive'}; Copy-Item (Join-Path $h.DirectoryName '*') '" + base + "' -Recurse -Force";
            var result = Sys.command("powershell", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", ps]);
            if (result != 0 || !isInstalled()) return "Haxe download/extraction failed (" + result + ")";

            Sys.putEnv("HAXEPATH", base);
            Sys.putEnv("PATH", base + ";" + Sys.getEnv("PATH"));
            var libs = Path.join([base, "haxelib"]);
            if (!FileSystem.exists(libs)) FileSystem.createDirectory(libs);
            Sys.putEnv("HAXELIB_PATH", libs);

            var setup = Sys.command(Path.join([base, "haxelib.exe"]), ["setup", libs]);
            if (setup != 0) return "Haxelib setup failed (" + setup + ")";

            var lime = Sys.command(Path.join([base, "haxelib.exe"]), ["install", "lime", "8.3.2"]);
            if (lime != 0) return "Lime installation failed (" + lime + ")";
            var openfl = Sys.command(Path.join([base, "haxelib.exe"]), ["install", "openfl", "9.5.2"]);
            if (openfl != 0) return "OpenFL installation failed (" + openfl + ")";
            var flixel = Sys.command(Path.join([base, "haxelib.exe"]), ["install", "flixel"]);
            if (flixel != 0) return "HaxeFlixel installation failed (" + flixel + ")";
            Sys.command(Path.join([base, "haxelib.exe"]), ["run", "lime", "setup", "-y"]);
            return "Haxe 4.3.7, Lime, OpenFL and HaxeFlixel installed";
        } catch (error:Dynamic) {
            return "Toolchain installation error: " + Std.string(error);
        }
        #else
        return "Toolchain installation is only available on Windows desktop";
        #end
    }

    public static function command(args:Array<String>):Int {
        #if sys
        if (!isInstalled()) return -1;
        var base = root();
        Sys.putEnv("HAXEPATH", base);
        Sys.putEnv("PATH", base + ";" + Sys.getEnv("PATH"));
        Sys.putEnv("HAXELIB_PATH", Path.join([base, "haxelib"]));
        return Sys.command(Path.join([base, "haxe.exe"]), args);
        #else
        return -1;
        #end
    }

    public static function lime(args:Array<String>):Int {
        #if sys
        if (!isInstalled()) return -1;
        var base = root();
        Sys.putEnv("HAXEPATH", base);
        Sys.putEnv("PATH", base + ";" + Sys.getEnv("PATH"));
        Sys.putEnv("HAXELIB_PATH", Path.join([base, "haxelib"]));
        return Sys.command(Path.join([base, "haxelib.exe"]), ["run", "lime"].concat(args));
        #else
        return -1;
        #end
    }

    #if sys
    private static function removeTree(path:String):Void {
        if (!FileSystem.exists(path)) return;
        for (entry in FileSystem.readDirectory(path)) {
            var child = Path.join([path, entry]);
            if (FileSystem.isDirectory(child)) removeTree(child) else FileSystem.deleteFile(child);
        }
        FileSystem.deleteDirectory(path);
    }
    #end
}