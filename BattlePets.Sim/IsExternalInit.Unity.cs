#if UNITY_2021_1_OR_NEWER
// Unity compiles the Sim package against netstandard2.1, where records'
// init accessors need this predefined type. The dotnet build (net8.0+) has
// it built in, so the shim is Unity-only.
namespace System.Runtime.CompilerServices
{
    internal static class IsExternalInit { }
}
#endif
