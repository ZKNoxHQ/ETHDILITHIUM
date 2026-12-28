namespace Standards

/-- `recompile f g …` compiles the body of each definition again, so that it calls the twins attached so far,
and attaches the result as its twin. The definitions must not be recursive. -/
macro "recompile " fs:ident* : command => do
  let cmds ← fs.mapM fun (f : Lean.Ident) => do
    let twin := Lean.mkIdentFrom f (f.getId ++ `again)
    let eq := Lean.mkIdentFrom f (f.getId ++ `eq_again)
    `(def $twin : type_of% @$f := by
        apply @Subtype.val _ (@$f = ·); apply @Subtype.mk _ (@$f = ·); delta $f; rfl
      @[csimp] theorem $eq : @$f = @$twin := by delta $twin; exact @Subtype.property _ (@$f = ·) _)
  return ⟨Lean.mkNullNode cmds⟩

end Standards
