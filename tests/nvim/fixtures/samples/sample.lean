theorem and_swap' (p q : Prop) (hp : p) (hq : q) : q ∧ p := by
  constructor
  · exact hq
  · exact hp

def double (n : Nat) : Nat := 2 * n

#eval double 21
