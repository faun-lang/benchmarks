(def gcd (a b) (if (< 0 b) (gcd b (% a b)) a))
(def coprime (a b) (if (< (gcd a b) 2) 1 0))
(def totient (a b) (if (< 0 b) (+ (coprime a b) (totient a (- b 1))) 0))
(def main (n) (if (< 0 n) (+ (totient n n) (main (- n 1))) 0))
