---
name: modeling-computation-runtime
description: Discover and verify a local Python runtime for an explicitly requested modeling capability, then record the actual entry point and native execution evidence. Use when a scientific owner needs a local Python module or an owner-provided probe/script; do not use to choose a model, algorithm, or default software stack.
---

# Modeling Computation Runtime

This is a narrow, Run-local capability adapter. The scientific owner retains the object, equations, inputs, parameters, approximations, acceptance criteria, and interpretation. A successful probe establishes only that the recorded local entry point could import the requested modules (and, if explicitly supplied, run the supplied script); it is not scientific evidence or a model-selection result.

## Use

State the required Python modules and the natural artifact path that will hold the JSON evidence. Run `tools/probe_modeling_runtime.ps1` with `-RequiredModule` and a new, explicit `-OutputPath`. The tool discovers candidate interpreters from `Get-Command`, the `py` launcher, `CONDA_PREFIX`, `VIRTUAL_ENV`, and an owner-supplied explicit interpreter path. It does not prefer a machine-specific distribution path.

Inspect both `status` (runtime capability) and `executionStatus` (the owner-supplied action) before continuing. The process exit code is deterministic: capability success is `0`, `unsupported` is `2`, `backend-unavailable` is `3`, `adapter-failed` is `4`, and an executed owner probe or run failure is `5`.

Runtime capability `status`:

- `available`: a normally discovered or explicitly selected interpreter imported every requested module.
- `unsupported`: an interpreter ran, but none met the requested module capability.
- `backend-unavailable`: no usable Python interpreter could be launched.
- `adapter-failed`: adapter validation or probing failed; inspect the recorded failure rather than treating it as a scientific result.
- `fallback-used`: only an owner-supplied `-FallbackPythonPath` was selected, with `-AllowFallback -FallbackReason <scientific limitation>`; inspect that persisted limitation before relying on it.

Owner action `executionStatus`:

- `not-requested`: no owner probe or run was requested.
- `not-run-capability-unavailable`: an action was requested, but no suitable runtime was found, so it was not executed.
- `succeeded`: every requested owner probe/run exited zero.
- `probe-failed`, `run-failed`, or `probe-and-run-failed`: the named action failed; inspect its exact exit code, stdout, and stderr. A simultaneous `status=available` means only that the runtime capability exists and must never hide this execution failure.

Use `-ProbeScript` only for an owner-provided, declared-no-side-effects Python probe and add `-ProbeScriptDeclaredNoSideEffects`. Use `-RunScript` only when the owner explicitly authorizes that exact script and arguments. The JSON records the exact script path and SHA-256, but Git/frozen-artifact ownership remains with the scientific owner. The adapter never installs packages, changes an environment, guesses parameters, chooses an algorithm/model, or executes a script merely because it is present. It never overwrites an output path.

Keep the JSON with the scientific object's natural evidence, then use `verify-model-execution` to assess fidelity, numerical meaning, discrimination, and claim boundaries. Do not promote runtime availability, fallback use, or a zero process exit code into a scientific conclusion.
