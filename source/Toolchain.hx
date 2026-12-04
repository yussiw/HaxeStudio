package;

import haxe.io.Path;

#if sys
import sys.FileSystem;
import sys.io.File;
import sys.thread.Thread;
#end

class Toolchain {
    public static function root():String {
        var appData = Sys.getEnv("APPDATA");
        if (appData == null || appData == "") appData = Sys.getCwd();
        return Path.join([appData, "HaxeStudio", "toolchain"]);
    }

    public static function stateRoot():String {
        return Path.directory(root());
    }

    public static function isInstalled():Bool {
        #if sys
        return FileSystem.exists(Path.join([root(), "haxe.exe"])) &&
            FileSystem.exists(Path.join([root(), "haxelib.exe"])) &&
            FileSystem.exists(Path.join([stateRoot(), "setup.complete"]));
        #else
        return false;
        #end
    }

    public static function statusPath():String {
        return Path.join([stateRoot(), "install-status.txt"]);
    }

    public static function resultPath():String {
        return Path.join([stateRoot(), "install-result.txt"]);
    }

    public static function startInstall(installLime:Bool, installOpenFL:Bool, installFlixel:Bool):Void {
        #if sys
        var base = root();
        var parent = stateRoot();
        if (!FileSystem.exists(parent)) FileSystem.createDirectory(parent);
        if (FileSystem.exists(resultPath())) FileSystem.deleteFile(resultPath());
        writeStatus("Preparing installation...");
        Thread.create(function() {
            var result = installSelected(installLime, installOpenFL, installFlixel);
            try File.saveContent(resultPath(), result) catch (_:Dynamic) {}
        });
        #end
    }

    private static function installSelected(installLime:Bool, installOpenFL:Bool, installFlixel:Bool):String {
        #if sys
        var base = root();
        var parent = stateRoot();
        var archive = Path.join([parent, "haxe-4.3.7-win64.zip"]);
        var temp = Path.join([parent, "extract"]);
        try {
            if (!FileSystem.exists(base)) FileSystem.createDirectory(base);
            if (FileSystem.exists(temp)) removeTree(temp);
            FileSystem.createDirectory(temp);

            writeStatus("Downloading Haxe 4.3.7...");
            var url = "https://github.com/HaxeFoundation/haxe/releases/download/4.3.7/haxe-4.3.7-win64.zip";
            var ps = "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; try { Invoke-WebRequest -Uri '" + url + "' -OutFile '" + psQuote(archive) + "' -UseBasicParsing; $hash=(Get-FileHash -LiteralPath '" + psQuote(archive) + "' -Algorithm SHA256).Hash.ToLower(); if ($hash -ne '29f7acb0fb9fc66a2b9f6bd9453af3474ccb14ebd9fd0142f351d7311c4010c9') { throw 'Haxe archive checksum mismatch' }; Expand-Archive -LiteralPath '" + psQuote(archive) + "' -DestinationPath '" + psQuote(temp) + "' -Force; $h=Get-ChildItem -LiteralPath '" + psQuote(temp) + "' -Filter haxe.exe -File -Recurse | Select-Object -First 1; if ($null -eq $h) { throw 'haxe.exe not found in archive' }; & robocopy $h.DirectoryName '" + psQuote(base) + "' /E /NFL /NDL /NJH /NJS /NC /NS; if ($LASTEXITCODE -ge 8) { throw 'Could not copy Haxe files' }; if (!(Test-Path -LiteralPath (Join-Path '" + psQuote(base) + "' 'haxe.exe'))) { throw 'haxe.exe missing after extraction' }; exit 0 } catch { Write-Error $_; exit 21 }";
            var download = Sys.command("powershell", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", ps]);
            if (download != 0 || !FileSystem.exists(Path.join([base, "haxe.exe"]))) return "Haxe download/extraction failed (exit " + download + "). Check network access and retry.";

            Sys.putEnv("HAXEPATH", base);
            Sys.putEnv("PATH", base + ";" + Sys.getEnv("PATH"));
            var libs = Path.join([base, "haxelib"]);
            if (!FileSystem.exists(libs)) FileSystem.createDirectory(libs);
            Sys.putEnv("HAXELIB_PATH", libs);

            writeStatus("Configuring Haxelib...");
            var setup = Sys.command(Path.join([base, "haxelib.exe"]), ["setup", libs]);
            if (setup != 0) return "Haxelib setup failed (" + setup + ")";

            if (installLime) {
                writeStatus("Installing Lime...");
                var lime = Sys.command(Path.join([base, "haxelib.exe"]), ["install", "lime", "8.3.2"]);
                if (lime != 0) return "Lime installation failed (" + lime + ")";
            }
            if (installOpenFL) {
                writeStatus("Installing OpenFL...");
                var openfl = Sys.command(Path.join([base, "haxelib.exe"]), ["install", "openfl", "9.5.2"]);
                if (openfl != 0) return "OpenFL installation failed (" + openfl + ")";
            }
            if (installFlixel) {
                writeStatus("Installing HaxeFlixel...");
                var flixel = Sys.command(Path.join([base, "haxelib.exe"]), ["install", "flixel"]);
                if (flixel != 0) return "HaxeFlixel installation failed (" + flixel + ")";
            }
            if (installLime || installOpenFL) {
                writeStatus("Finishing Lime configuration...");
                Sys.command(Path.join([base, "haxelib.exe"]), ["run", "lime", "setup", "-y"]);
            }
            File.saveContent(Path.join([parent, "setup.complete"]), "HaxeStudio toolchain configured");
            writeStatus("Installation complete");
            if (FileSystem.exists(archive)) FileSystem.deleteFile(archive);
            if (FileSystem.exists(temp)) removeTree(temp);
            return "OK";
        } catch (error:Dynamic) {
            return "Installation error: " + Std.string(error);
        }
        #else
        return "Toolchain installation is only available on Windows desktop";
        #end
    }

    private static function writeStatus(value:String):Void {
        #if sys
        try File.saveContent(statusPath(), value) catch (_:Dynamic) {}
        #end
    }

    private static function psQuote(value:String):String {
        return StringTools.replace(value, "'", "''");
    }

    public static function command(args:Array<String>):Int {
        #if sys
        if (!isInstalled()) return -1;
        prepareEnvironment();
        return Sys.command(Path.join([root(), "haxe.exe"]), args);
        #else
        return -1;
        #end
    }

    public static function lime(args:Array<String>):Int {
        #if sys
        if (!isInstalled()) return -1;
        prepareEnvironment();
        return Sys.command(Path.join([root(), "haxelib.exe"]), ["run", "lime"].concat(args));
        #else
        return -1;
        #end
    }

    #if sys
    private static function prepareEnvironment():Void {
        var base = root();
        Sys.putEnv("HAXEPATH", base);
        Sys.putEnv("PATH", base + ";" + Sys.getEnv("PATH"));
        Sys.putEnv("HAXELIB_PATH", Path.join([base, "haxelib"]));
    }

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
