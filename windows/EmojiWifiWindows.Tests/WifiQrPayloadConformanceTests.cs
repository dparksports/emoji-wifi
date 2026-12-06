using EmojiWifiWindows.Services;
using System;
using System.IO;
using System.Text.Json;
using Xunit;

namespace EmojiWifiWindows.Tests
{
    /// <summary>
    /// Runs the shared monorepo vectors (core/vectors/wifi-payload.json) against
    /// the Windows implementation, keeping it behavior-identical to the macOS
    /// and any future ports. See core/spec.md.
    /// </summary>
    public class WifiQrPayloadConformanceTests
    {
        private static readonly JsonSerializerOptions JsonOptions = new()
        {
            PropertyNameCaseInsensitive = true,
        };

        private sealed class BuildCase
        {
            public string Name { get; set; } = "";
            public string Ssid { get; set; } = "";
            public string Password { get; set; } = "";
            public string AuthType { get; set; } = "";
            public bool Hidden { get; set; }
            public string Payload { get; set; } = "";
        }

        private sealed class ParseCase
        {
            public string Name { get; set; } = "";
            public string Payload { get; set; } = "";
            public string? Ssid { get; set; }
            public string? Password { get; set; }
        }

        private sealed class Vectors
        {
            public BuildCase[] Build { get; set; } = Array.Empty<BuildCase>();
            public ParseCase[] Parse { get; set; } = Array.Empty<ParseCase>();
        }

        /// <summary>
        /// Locates core/vectors/wifi-payload.json by walking up from the test
        /// run directory to the monorepo root, so the test works regardless of
        /// the build output layout.
        /// </summary>
        private static string FindVectorsFile()
        {
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null && dir.Parent != null)
            {
                var candidate = Path.Combine(dir.FullName, "core", "vectors", "wifi-payload.json");
                if (File.Exists(candidate))
                {
                    return candidate;
                }
                dir = dir.Parent;
            }
            throw new FileNotFoundException(
                "core/vectors/wifi-payload.json not found — the test suite must run inside the emoji-wifi monorepo checkout.");
        }

        private static Vectors LoadVectors()
        {
            string json = File.ReadAllText(FindVectorsFile());
            return JsonSerializer.Deserialize<Vectors>(json, JsonOptions)
                ?? throw new InvalidOperationException("Failed to deserialize wifi-payload.json");
        }

        [Fact]
        public void SharedBuildVectors()
        {
            var vectors = LoadVectors();
            Assert.Equal(5, vectors.Build.Length);
            foreach (var testCase in vectors.Build)
            {
                string payload = WifiQrPayload.Build(
                    testCase.Ssid,
                    testCase.Password,
                    testCase.AuthType,
                    testCase.Hidden);
                Assert.Equal(testCase.Payload, payload);
            }
        }

        [Fact]
        public void SharedParseVectors()
        {
            var vectors = LoadVectors();
            Assert.Equal(6, vectors.Parse.Length);
            foreach (var testCase in vectors.Parse)
            {
                var (ssid, password) = WifiQrPayload.Parse(testCase.Payload);
                Assert.Equal(testCase.Ssid, ssid);
                Assert.Equal(testCase.Password, password);
            }
        }
    }
}
