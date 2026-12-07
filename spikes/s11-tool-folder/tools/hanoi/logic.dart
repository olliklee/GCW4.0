int hanoiMoves(int n) { if (n < 0) throw ArgumentError('n<0'); return (1 << n) - 1; }
