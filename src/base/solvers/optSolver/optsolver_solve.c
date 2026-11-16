/*
 * optsolver_solve: MEX gateway from The COBRA Toolbox to the optSolver library (Gurobi and MOSEK backends).
 *
 *   caps = optsolver_solve('capabilities')
 *   out  = optsolver_solve(problem, options)
 *
 * Contract: specs/20261115-173718-runmat-testall-optsolver/contracts/optsolver-mex.md
 * Built for RunMat with src/base/solvers/optSolver/buildOptSolverMex.sh (`runmat mex --R2018a`), against the C
 * interface of optSolver (feature 005-c-abi, header src/capi/optsolver.h, interface version 1.x).
 *
 * Data: the problem's arrays are handed to optSolver as borrowed pointers into the input arrays; this gateway makes
 * no copy of its own (sparse indices are mwIndex, i.e. size_t, as optsolver_csc expects). Only the cone list, which
 * the C interface takes as an array of structs, is assembled here (one small struct per cone).
 *
 * Environments: one optSolver environment per backend is created on first use, kept in static storage, and freed
 * by a mexAtExit handler, so a backend's licence is checked once per session. Calls are not concurrent.
 *
 * Feature 20261115-173718-runmat-testall-optsolver (T032).
 */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "mex.h"
#include "optsolver.h"

#define NUM_BACKENDS 2

static optsolver_env *g_env[NUM_BACKENDS + 1] = {NULL, NULL, NULL};
static int g_exit_registered = 0;

static void free_environments(void)
{
    int b;
    for (b = 1; b <= NUM_BACKENDS; ++b) {
        if (g_env[b] != NULL) {
            optsolver_env_free(g_env[b]);
            g_env[b] = NULL;
        }
    }
}

static const char *backend_label(int32_t backend)
{
    return backend == OPTSOLVER_BACKEND_GUROBI ? "gurobi" : "mosek";
}

/* Raise a MEX error for an optSolver error code, with the library's message. Does not return. */
static void raise_optsolver_error(int32_t code, const char *context)
{
    const char *id;
    char text[1024];
    char *message = optsolver_last_error_message();
    switch (code) {
    case OPTSOLVER_ERR_INVALID: id = "optsolver:invalid"; break;
    case OPTSOLVER_ERR_TOO_LARGE: id = "optsolver:tooLarge"; break;
    case OPTSOLVER_ERR_UNSUPPORTED: id = "optsolver:unsupported"; break;
    case OPTSOLVER_ERR_PARAMETER_CONFLICT: id = "optsolver:parameterConflict"; break;
    case OPTSOLVER_ERR_SOLVER: id = "optsolver:solver"; break;
    default: id = "optsolver:internal"; break;
    }
    if (code == OPTSOLVER_ERR_SOLVER) {
        snprintf(text, sizeof(text), "%s: %s (vendor code %d)", context, message != NULL ? message : "solver error",
                 (int)optsolver_last_error_solver_code());
    } else {
        snprintf(text, sizeof(text), "%s: %s", context, message != NULL ? message : "no message");
    }
    if (message != NULL) {
        optsolver_string_free(message);
    }
    mexErrMsgIdAndTxt(id, "%s", text);
}

static void check_abi(void)
{
    uint32_t abi = optsolver_abi_version();
    if ((abi >> 16) != OPTSOLVER_ABI_VERSION_MAJOR) {
        mexErrMsgIdAndTxt("optsolver:abi",
                          "optsolver_solve was built for optSolver C interface %d.x but the library is %u.%u",
                          OPTSOLVER_ABI_VERSION_MAJOR, (unsigned)(abi >> 16), (unsigned)(abi & 0xffffu));
    }
}

static optsolver_env *environment(int32_t backend)
{
    int32_t code;
    if (g_env[backend] == NULL) {
        code = optsolver_env_create(backend, &g_env[backend]);
        if (code != OPTSOLVER_OK) {
            g_env[backend] = NULL;
            raise_optsolver_error(code, backend_label(backend));
        }
        if (!g_exit_registered) {
            mexAtExit(free_environments);
            g_exit_registered = 1;
        }
    }
    return g_env[backend];
}

/* ---- capabilities ------------------------------------------------------------------------ */

static mxArray *cone_names(uint32_t bits)
{
    const char *names[16];
    int k, count = 0;
    for (k = OPTSOLVER_CONE_QUADRATIC; k <= OPTSOLVER_CONE_POSITIVE_SEMIDEFINITE; ++k) {
        if (bits & (1u << k)) {
            names[count++] = optsolver_cone_name(k);
        }
    }
    if (count == 0) {
        return mxCreateCharMatrixFromStrings(0, names);
    }
    return mxCreateCharMatrixFromStrings(count, names);
}

static mxArray *backend_caps(int32_t backend)
{
    static const char *fields[] = {"available", "reason", "lp", "qp", "conic", "cones", "version"};
    mxArray *s = mxCreateStructMatrix(1, 1, 7, fields);
    optsolver_caps *caps = NULL;
    int32_t code;
    uint32_t classes = 0, cones = 0;
    int usable = 0;
    const char *reason = "";
    const char *version = "";

    if (!optsolver_backend_compiled(backend)) {
        reason = "not compiled into the optSolver library";
    } else if (g_env[backend] != NULL) {
        code = optsolver_env_capabilities(g_env[backend], &caps);
    } else {
        code = optsolver_capabilities(backend, &caps);
    }
    if (caps != NULL) {
        usable = optsolver_caps_usable(caps);
        reason = optsolver_caps_reason(caps);
        classes = optsolver_caps_problem_classes(caps);
        cones = optsolver_caps_cones(caps);
        version = optsolver_caps_solver_version(caps);
    }
    mxSetField(s, 0, "available", mxCreateLogicalScalar(usable ? 1 : 0));
    mxSetField(s, 0, "reason", mxCreateString(reason != NULL ? reason : ""));
    mxSetField(s, 0, "lp", mxCreateLogicalScalar((classes & OPTSOLVER_CLASS_LP) ? 1 : 0));
    mxSetField(s, 0, "qp", mxCreateLogicalScalar((classes & OPTSOLVER_CLASS_QP) ? 1 : 0));
    mxSetField(s, 0, "conic", mxCreateLogicalScalar((classes & OPTSOLVER_CLASS_CONIC) ? 1 : 0));
    mxSetField(s, 0, "cones", cone_names(cones));
    mxSetField(s, 0, "version", mxCreateString(version != NULL ? version : ""));
    if (caps != NULL) {
        optsolver_caps_free(caps);
    }
    return s;
}

static mxArray *capabilities(void)
{
    static const char *fields[] = {"abiVersion", "backends", "gurobi", "mosek"};
    const char *compiled[NUM_BACKENDS];
    int count = 0;
    uint32_t abi = optsolver_abi_version();
    mxArray *s = mxCreateStructMatrix(1, 1, 4, fields);
    if (optsolver_backend_compiled(OPTSOLVER_BACKEND_GUROBI)) {
        compiled[count++] = "gurobi";
    }
    if (optsolver_backend_compiled(OPTSOLVER_BACKEND_MOSEK)) {
        compiled[count++] = "mosek";
    }
    mxSetField(s, 0, "abiVersion", mxCreateDoubleScalar((double)(abi >> 16) + (double)(abi & 0xffffu) / 1000.0));
    mxSetField(s, 0, "backends", mxCreateCharMatrixFromStrings(count, compiled));
    mxSetField(s, 0, "gurobi", backend_caps(OPTSOLVER_BACKEND_GUROBI));
    mxSetField(s, 0, "mosek", backend_caps(OPTSOLVER_BACKEND_MOSEK));
    return s;
}

/* ---- input helpers ----------------------------------------------------------------------- */

static const mxArray *field(const mxArray *s, const char *name, int required)
{
    const mxArray *f = mxGetField(s, 0, name);
    if (f == NULL && required) {
        mexErrMsgIdAndTxt("optsolver:invalid", "problem.%s is required", name);
    }
    return f;
}

/* A real double vector of the given length (or empty when allowed); returns a borrowed pointer. */
static const double *double_vector(const mxArray *a, const char *name, size_t len, int allow_empty)
{
    if (a == NULL || (allow_empty && mxGetNumberOfElements(a) == 0)) {
        return NULL;
    }
    if (!mxIsDouble(a) || mxIsComplex(a) || mxIsSparse(a)) {
        mexErrMsgIdAndTxt("optsolver:invalid", "%s must be a real full double array", name);
    }
    if ((size_t)mxGetNumberOfElements(a) != len) {
        mexErrMsgIdAndTxt("optsolver:invalid", "%s must have %zu elements, not %zu", name, len,
                          (size_t)mxGetNumberOfElements(a));
    }
    return mxGetDoubles(a);
}

static void sparse_matrix(const mxArray *a, const char *name, optsolver_csc *out)
{
    if (!mxIsSparse(a) || !mxIsDouble(a) || mxIsComplex(a)) {
        mexErrMsgIdAndTxt("optsolver:invalid", "%s must be a real sparse double matrix", name);
    }
    out->rows = (size_t)mxGetM(a);
    out->cols = (size_t)mxGetN(a);
    out->col_ptrs = (const size_t *)mxGetJc(a);
    out->row_indices = (const size_t *)mxGetIr(a);
    out->values = mxGetDoubles(a);
}

static double scalar_or(const mxArray *s, const char *name, double fallback)
{
    const mxArray *f = mxGetField(s, 0, name);
    if (f == NULL || mxGetNumberOfElements(f) == 0) {
        return fallback;
    }
    if (!mxIsDouble(f) && !mxIsLogical(f)) {
        mexErrMsgIdAndTxt("optsolver:invalid", "options.%s must be numeric", name);
    }
    return mxGetScalar(f);
}

/* ---- solve ------------------------------------------------------------------------------- */

static mxArray *array_field(const optsolver_result *r, int32_t which)
{
    size_t len = 0;
    const double *data = optsolver_result_array(r, which, &len);
    mxArray *a = mxCreateDoubleMatrix(len, len > 0 ? 1 : 0, mxREAL);
    if (len > 0) {
        memcpy(mxGetDoubles(a), data, len * sizeof(double));
    }
    return a;
}

static mxArray *solve(const mxArray *problemIn, const mxArray *optionsIn)
{
    static const char *outFields[] = {"status", "limitReason", "solutionReturned", "x", "y", "z", "zl", "zu", "s",
                                      "rowActivity", "objective", "bound", "verification", "verificationFailures",
                                      "rawStatus", "solverName", "solverVersion", "solveTime"};
    optsolver_problem problem;
    optsolver_options options;
    optsolver_csc A, Q, F;
    optsolver_cone *cones = NULL;
    optsolver_param *raw = NULL;
    char **rawNameStorage = NULL;
    optsolver_result *result = NULL;
    mxArray *out;
    const mxArray *f;
    char *backendName;
    int32_t backend, code;
    size_t m, n, i, k = 0, numCones = 0, numRaw = 0;
    double value;
    char text[4096];
    size_t pos;

    if (!mxIsStruct(problemIn) || !mxIsStruct(optionsIn)) {
        mexErrMsgIdAndTxt("optsolver:invalid", "usage: out = optsolver_solve(problem, options), both structs");
    }

    /* backend */
    f = mxGetField(optionsIn, 0, "backend");
    if (f == NULL || !mxIsChar(f)) {
        mexErrMsgIdAndTxt("optsolver:invalid", "options.backend must be 'gurobi' or 'mosek'");
    }
    backendName = mxArrayToString(f);
    if (strcmp(backendName, "gurobi") == 0) {
        backend = OPTSOLVER_BACKEND_GUROBI;
    } else if (strcmp(backendName, "mosek") == 0) {
        backend = OPTSOLVER_BACKEND_MOSEK;
    } else {
        mxFree(backendName);
        mexErrMsgIdAndTxt("optsolver:invalid", "options.backend must be 'gurobi' or 'mosek'");
    }
    mxFree(backendName);

    /* problem */
    memset(&problem, 0, sizeof(problem));
    problem.struct_size = (uint32_t)sizeof(problem);
    sparse_matrix(field(problemIn, "A", 1), "problem.A", &A);
    problem.A = A;
    m = A.rows;
    n = A.cols;
    problem.c = double_vector(field(problemIn, "c", 1), "problem.c", n, 0);
    problem.l = double_vector(field(problemIn, "lb", 1), "problem.lb", n, 0);
    problem.u = double_vector(field(problemIn, "ub", 1), "problem.ub", n, 0);
    problem.b_l = double_vector(field(problemIn, "rowLower", 1), "problem.rowLower", m, 0);
    problem.b_u = double_vector(field(problemIn, "rowUpper", 1), "problem.rowUpper", m, 0);
    f = field(problemIn, "sense", 1);
    {
        char *sense = mxArrayToString(f);
        if (sense == NULL || (strcmp(sense, "min") != 0 && strcmp(sense, "max") != 0)) {
            if (sense != NULL) {
                mxFree(sense);
            }
            mexErrMsgIdAndTxt("optsolver:invalid", "problem.sense must be 'min' or 'max'");
        }
        problem.sense = strcmp(sense, "max") == 0 ? OPTSOLVER_SENSE_MAXIMISE : OPTSOLVER_SENSE_MINIMISE;
        mxFree(sense);
    }
    problem.gamma = scalar_or(problemIn, "gamma", 0.0);
    f = field(problemIn, "Q", 0);
    if (f != NULL && mxGetNumberOfElements(f) > 0) {
        sparse_matrix(f, "problem.Q", &Q);
        problem.Q = &Q;
    }
    f = field(problemIn, "F", 0);
    if (f != NULL && mxGetNumberOfElements(f) > 0) {
        const double *types, *dims, *alpha = NULL;
        sparse_matrix(f, "problem.F", &F);
        problem.F = &F;
        k = F.rows;
        problem.g = double_vector(field(problemIn, "g", 1), "problem.g", k, 0);
        f = field(problemIn, "coneType", 1);
        numCones = (size_t)mxGetNumberOfElements(f);
        types = double_vector(f, "problem.coneType", numCones, 0);
        dims = double_vector(field(problemIn, "coneDim", 1), "problem.coneDim", numCones, 0);
        f = field(problemIn, "coneAlpha", 0);
        if (f != NULL && mxGetNumberOfElements(f) > 0) {
            alpha = double_vector(f, "problem.coneAlpha", numCones, 0);
        }
        cones = (optsolver_cone *)mxCalloc(numCones > 0 ? numCones : 1, sizeof(optsolver_cone));
        for (i = 0; i < numCones; ++i) {
            cones[i].kind = (int32_t)types[i];
            cones[i].dim = (size_t)dims[i];
            if (alpha != NULL && (cones[i].kind == OPTSOLVER_CONE_PRIMAL_POWER ||
                                  cones[i].kind == OPTSOLVER_CONE_DUAL_POWER)) {
                cones[i].exponents = &alpha[i];
                cones[i].exponents_len = 1;
            }
        }
        problem.cones = cones;
        problem.num_cones = numCones;
    }

    /* options */
    optsolver_options_init(&options);
    options.primal_feasibility_tolerance = scalar_or(optionsIn, "primalFeasTol", mxGetNaN());
    options.dual_feasibility_tolerance = scalar_or(optionsIn, "dualFeasTol", mxGetNaN());
    options.time_limit = scalar_or(optionsIn, "timeLimit", mxGetNaN());
    options.memory_limit_gb = scalar_or(optionsIn, "memLimitGB", mxGetNaN());
    value = scalar_or(optionsIn, "solverLog", mxGetNaN());
    if (!isnan(value)) {
        options.solver_log = value != 0.0 ? 1 : 0;
    }
    f = mxGetField(optionsIn, 0, "rawNames");
    if (f != NULL && mxGetNumberOfElements(f) > 0) {
        const double *rawValues;
        size_t cols = (size_t)mxGetN(f);
        const mxChar *chars = mxGetChars(f);
        numRaw = (size_t)mxGetM(f);
        rawValues = double_vector(mxGetField(optionsIn, 0, "rawValues"), "options.rawValues", numRaw, 0);
        raw = (optsolver_param *)mxCalloc(numRaw, sizeof(optsolver_param));
        rawNameStorage = (char **)mxCalloc(numRaw, sizeof(char *));
        for (i = 0; i < numRaw; ++i) {
            size_t c, len = 0;
            char *name = (char *)mxCalloc(cols + 1, 1);
            for (c = 0; c < cols; ++c) {
                name[c] = (char)chars[i + c * numRaw];
            }
            len = cols;
            while (len > 0 && (name[len - 1] == ' ' || name[len - 1] == '\0')) {
                name[--len] = '\0';
            }
            rawNameStorage[i] = name;
            raw[i].name = name;
            /* a whole-number value is passed as an integer parameter, any other as a double */
            if (rawValues[i] == floor(rawValues[i]) && fabs(rawValues[i]) < 9.0e15) {
                raw[i].type = OPTSOLVER_PARAM_INT;
                raw[i].int_value = (int64_t)rawValues[i];
            } else {
                raw[i].type = OPTSOLVER_PARAM_DOUBLE;
                raw[i].double_value = rawValues[i];
            }
        }
        options.raw = raw;
        options.num_raw = numRaw;
    }

    code = optsolver_solve(environment(backend), &problem, &options, &result);
    if (cones != NULL) {
        mxFree(cones);
    }
    if (raw != NULL) {
        for (i = 0; i < numRaw; ++i) {
            mxFree(rawNameStorage[i]);
        }
        mxFree(rawNameStorage);
        mxFree(raw);
    }
    if (code != OPTSOLVER_OK) {
        raise_optsolver_error(code, backend_label(backend));
    }

    out = mxCreateStructMatrix(1, 1, 18, outFields);
    mxSetField(out, 0, "status", mxCreateString(optsolver_status_name(optsolver_result_status(result))));
    mxSetField(out, 0, "limitReason",
               mxCreateString(optsolver_result_limit_reason(result) == OPTSOLVER_LIMIT_NONE
                                  ? ""
                                  : optsolver_limit_reason_name(optsolver_result_limit_reason(result))));
    mxSetField(out, 0, "solutionReturned", mxCreateString(optsolver_returned_name(optsolver_result_returned(result))));
    mxSetField(out, 0, "x", array_field(result, OPTSOLVER_ARRAY_X));
    mxSetField(out, 0, "y", array_field(result, OPTSOLVER_ARRAY_Y));
    mxSetField(out, 0, "z", array_field(result, OPTSOLVER_ARRAY_Z));
    mxSetField(out, 0, "zl", array_field(result, OPTSOLVER_ARRAY_Z_L));
    mxSetField(out, 0, "zu", array_field(result, OPTSOLVER_ARRAY_Z_U));
    mxSetField(out, 0, "s", array_field(result, OPTSOLVER_ARRAY_S));
    mxSetField(out, 0, "rowActivity", array_field(result, OPTSOLVER_ARRAY_ROW_ACTIVITY));
    if (!optsolver_result_objective(result, &value)) {
        value = mxGetNaN();
    }
    mxSetField(out, 0, "objective", mxCreateDoubleScalar(value));
    if (!optsolver_result_bound(result, &value)) {
        value = mxGetNaN();
    }
    mxSetField(out, 0, "bound", mxCreateDoubleScalar(value));
    mxSetField(out, 0, "verification",
               mxCreateString(optsolver_verification_name(optsolver_result_verification(result))));

    /* names of the failed verification measures, comma-separated */
    text[0] = '\0';
    pos = 0;
    for (i = 0; i < optsolver_result_measure_count(result); ++i) {
        optsolver_measure measure;
        if (optsolver_result_measure(result, i, &measure) == OPTSOLVER_OK && measure.verdict == OPTSOLVER_VERDICT_FAIL &&
            pos < sizeof(text) - 1) {
            pos += (size_t)snprintf(text + pos, sizeof(text) - pos, "%s%s", pos > 0 ? "," : "", measure.name);
        }
    }
    mxSetField(out, 0, "verificationFailures", mxCreateString(text));

    /* raw solver status, name=code pairs */
    text[0] = '\0';
    pos = 0;
    for (i = 0; i < optsolver_result_raw_status_count(result); ++i) {
        int64_t rawCode = 0;
        const char *name = optsolver_result_raw_status(result, i, &rawCode);
        if (pos < sizeof(text) - 1) {
            pos += (size_t)snprintf(text + pos, sizeof(text) - pos, "%s%s=%lld", pos > 0 ? "," : "",
                                    name != NULL ? name : "?", (long long)rawCode);
        }
    }
    mxSetField(out, 0, "rawStatus", mxCreateString(text));
    mxSetField(out, 0, "solverName", mxCreateString(optsolver_result_solver_name(result)));
    mxSetField(out, 0, "solverVersion", mxCreateString(optsolver_result_solver_version(result)));
    mxSetField(out, 0, "solveTime", mxCreateDoubleScalar(optsolver_result_timings(result).solve));
    optsolver_result_free(result);
    return out;
}

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    (void)nlhs;
    check_abi();
    if (nrhs == 1 && mxIsChar(prhs[0])) {
        char *command = mxArrayToString(prhs[0]);
        int isCaps = command != NULL && strcmp(command, "capabilities") == 0;
        if (command != NULL) {
            mxFree(command);
        }
        if (!isCaps) {
            mexErrMsgIdAndTxt("optsolver:invalid", "unknown command; use optsolver_solve('capabilities')");
        }
        plhs[0] = capabilities();
        return;
    }
    if (nrhs != 2) {
        mexErrMsgIdAndTxt("optsolver:invalid",
                          "usage: caps = optsolver_solve('capabilities') or out = optsolver_solve(problem, options)");
    }
    plhs[0] = solve(prhs[0], prhs[1]);
}
