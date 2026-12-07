String rot13(String s) => String.fromCharCodes(s.runes.map((c) {
  if (c >= 65 && c <= 90) return (c - 65 + 13) % 26 + 65;
  if (c >= 97 && c <= 122) return (c - 97 + 13) % 26 + 97;
  return c;
}));
