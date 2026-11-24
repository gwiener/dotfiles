;; extends

; Fold a decorated definition from its first decorator rather than from the
; `def`/`class` line. Upstream folds.scm lists only (function_definition) and
; (class_definition), so closing a fold leaves the decorators dangling above it.
; Covers decorated classes too -- the grammar uses one node type for both.
(decorated_definition) @fold
