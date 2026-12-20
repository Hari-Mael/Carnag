using System;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;

public static class CarnagBuild
{
    private const string RequiredUnityVersionPrefix = "2022.3";
    private const string OutputPath = "build/Android/Carnag.apk";
    private const AndroidArchitecture TargetArchitectures =
        AndroidArchitecture.ARMv7 | AndroidArchitecture.ARM64 | AndroidArchitecture.X86;

    public static void BuildAndroid()
    {
        if (!Application.unityVersion.StartsWith(RequiredUnityVersionPrefix))
        {
            throw new InvalidOperationException(
                $"Unity {RequiredUnityVersionPrefix}.x requis pour Android 5.1 et plus, version trouvée : {Application.unityVersion}");
        }

        PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel22;
        PlayerSettings.Android.targetArchitectures = TargetArchitectures;
        PlayerSettings.Android.splitApplicationBinary = false;
        EditorUserBuildSettings.buildAppBundle = false;

        string[] scenes = EditorBuildSettings.scenes
            .Where(scene => scene.enabled)
            .Select(scene => scene.path)
            .ToArray();
        if (scenes.Length == 0)
        {
            throw new InvalidOperationException("Aucune scène activée dans Build Settings.");
        }

        Directory.CreateDirectory(Path.GetDirectoryName(OutputPath));
        BuildReport report = BuildPipeline.BuildPlayer(scenes, OutputPath, BuildTarget.Android, BuildOptions.None);
        if (report.summary.result != BuildResult.Succeeded)
        {
            throw new InvalidOperationException($"Build Android échoué : {report.summary.result}");
        }
    }
}
