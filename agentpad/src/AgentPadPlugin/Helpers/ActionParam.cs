namespace Loupedeck.AgentPadPlugin
{
    using System;

    /// <summary>
    /// Extracts the trailing parameter identifier from Loupedeck SDK action parameter strings
    /// (which may arrive qualified with <c>___</c>, <c>.</c>, or <c>:</c> prefixes).
    /// </summary>
    internal static class ActionParam
    {
        public static String Extract(String raw, String fallback = "", Char secondarySeparator = '.')
        {
            if (String.IsNullOrEmpty(raw))
            {
                return fallback;
            }

            var sep = raw.LastIndexOf("___", StringComparison.Ordinal);
            if (sep >= 0 && sep + 3 < raw.Length)
            {
                return raw.Substring(sep + 3);
            }

            var idx = raw.LastIndexOf(secondarySeparator);
            return idx >= 0 && idx < raw.Length - 1 ? raw.Substring(idx + 1) : raw;
        }
    }
}
