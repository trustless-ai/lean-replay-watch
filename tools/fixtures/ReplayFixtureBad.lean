import Lean
open Lean Elab Command
-- Control: a theorem written into the .olean WITHOUT the kernel check. leanchecker must reject it.
set_option debug.skipKernelTC true in
run_cmd liftCoreM <| addDecl (.thmDecl { name := `replayFixtureUnchecked, levelParams := [], type := mkConst ``False, value := mkConst ``True.intro })
