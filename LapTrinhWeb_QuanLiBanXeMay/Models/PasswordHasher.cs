using System;
using System.Security.Cryptography;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public static class PasswordHasher
    {
        // Salt is limited to 16 bytes by the current EDMX/database schema.
        public const int CurrentIterations = 600000;
        private const int LegacyIterations = 100000;
        private const int SaltSize = 16;
        private const int HashSize = 32;
        private const int MaximumAcceptedIterations = 1000000;

        private static readonly byte[] DummySalt = new byte[SaltSize]
        {
            0x37, 0xA1, 0x42, 0x09, 0x91, 0xD4, 0x61, 0x28,
            0xB0, 0x73, 0x15, 0xC8, 0x2A, 0x4F, 0xE3, 0x6D
        };

        private static readonly Lazy<byte[]> DummyHash = new Lazy<byte[]>(() => Derive(
            "invalid-account-dummy-value", DummySalt, CurrentIterations, HashAlgorithmName.SHA256));

        public static void Hash(string password, out byte[] salt, out byte[] hash)
        {
            if (password == null) throw new ArgumentNullException("password");

            salt = new byte[SaltSize];
            using (var rng = RandomNumberGenerator.Create())
                rng.GetBytes(salt);

            hash = Derive(password, salt, CurrentIterations, HashAlgorithmName.SHA256);
        }

        public static bool Verify(string password, byte[] salt, byte[] expectedHash, int? storedIterations)
        {
            if (password == null || salt == null || expectedHash == null || expectedHash.Length != HashSize)
                return false;

            int iterations = storedIterations ?? LegacyIterations;
            if (iterations < 10000 || iterations > MaximumAcceptedIterations || salt.Length != SaltSize)
                return false;

            // Existing records were made with Rfc2898DeriveBytes' SHA-1 default at 100k.
            // New records use SHA-256 at 600k; the iteration count identifies the scheme
            // without requiring a database/EDMX migration.
            HashAlgorithmName algorithm = iterations <= LegacyIterations
                ? HashAlgorithmName.SHA1
                : HashAlgorithmName.SHA256;

            byte[] actualHash = Derive(password, salt, iterations, algorithm);
            return FixedTimeEquals(actualHash, expectedHash);
        }

        public static bool NeedsUpgrade(int? storedIterations)
        {
            return !storedIterations.HasValue || storedIterations.Value < CurrentIterations;
        }

        public static void BurnForUnknownAccount(string password)
        {
            byte[] candidate = Derive(password ?? string.Empty, DummySalt, CurrentIterations, HashAlgorithmName.SHA256);
            FixedTimeEquals(candidate, DummyHash.Value);
        }

        private static byte[] Derive(string password, byte[] salt, int iterations, HashAlgorithmName algorithm)
        {
            using (var pbkdf2 = new Rfc2898DeriveBytes(password, salt, iterations, algorithm))
                return pbkdf2.GetBytes(HashSize);
        }

        private static bool FixedTimeEquals(byte[] left, byte[] right)
        {
            if (left == null || right == null || left.Length != right.Length) return false;
            int difference = 0;
            for (int i = 0; i < left.Length; i++) difference |= left[i] ^ right[i];
            return difference == 0;
        }
    }
}
