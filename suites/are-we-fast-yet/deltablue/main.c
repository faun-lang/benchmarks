// DeltaBlue: an incremental constraint solver, on a chain of N variables and on
// N scaled pairs of variables.
// A C translation of Are We Fast Yet's benchmarks/C++/src/deltablue.h and
// deltablue.cpp (Mario Wolczko's terms, see AWFY's LICENSE.md), changed to take
// its size as an argument and to print the marks each test used. A strength is
// its number, without the dictionaries that look it up by name, a
// constraint's kind is a tag its functions switch on, and the walks that took
// a closure are loops.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// AWFY's Vector: an array that grows at its end and is taken from its front.
typedef struct {
    void **storage;
    size_t capacity;
    size_t first;
    size_t last;
} Vector;

static Vector *vector_new(size_t capacity) {
    Vector *v = malloc(sizeof *v);
    *v = (Vector){capacity ? malloc(capacity * sizeof(void *)) : NULL, capacity, 0, 0};
    return v;
}

static void vector_free(Vector *v) {
    free(v->storage);
    free(v);
}

static void vector_append(Vector *v, void *elem) {
    if (v->storage == NULL) {
        v->capacity = 10;
        v->storage = malloc(v->capacity * sizeof(void *));
    } else if (v->last >= v->capacity) {
        v->capacity *= 2;
        v->storage = realloc(v->storage, v->capacity * sizeof(void *));
    }
    v->storage[v->last++] = elem;
}

static Vector *vector_with(void *elem) {
    Vector *v = vector_new(1);
    vector_append(v, elem);
    return v;
}

static bool vector_is_empty(const Vector *v) { return v->last == v->first; }
static size_t vector_size(const Vector *v) { return v->last - v->first; }
static void *vector_at(const Vector *v, size_t i) { return v->storage[v->first + i]; }

static void *vector_remove_first(Vector *v) {
    if (vector_is_empty(v)) return NULL;
    v->first += 1;
    return v->storage[v->first - 1];
}

static void vector_remove(Vector *v, const void *obj) {
    size_t new_last = v->first;
    for (size_t i = v->first; i < v->last; i++) {
        if (v->storage[i] != obj) v->storage[new_last++] = v->storage[i];
    }
    v->last = new_last;
}

static void vector_swap(Vector *v, size_t i, size_t j) {
    void *t = v->storage[i];
    v->storage[i] = v->storage[j];
    v->storage[j] = t;
}

typedef int (*Compare)(const void *, const void *);

// AWFY's own sort, a quicksort on the median of three.
static void vector_sort_range(Vector *v, size_t i, size_t j, Compare c) {
    size_t n = j + 1 - i;
    if (n <= 1) return;
    void *di = v->storage[i];
    void *dj = v->storage[j];
    if (c(di, dj) > 0) {
        vector_swap(v, i, j);
        void *tt = di;
        di = dj;
        dj = tt;
    }
    if (n > 2) {
        size_t ij = (i + j) / 2;
        void *dij = v->storage[ij];
        if (c(di, dij) <= 0) {
            if (c(dij, dj) > 0) {
                vector_swap(v, j, ij);
                dij = dj;
            }
        } else {
            vector_swap(v, i, ij);
            dij = di;
        }
        if (n > 3) {
            size_t k = i;
            size_t l = j - 1;
            while (true) {
                while (k <= l && c(dij, v->storage[l]) <= 0) l -= 1;
                k += 1;
                while (k <= l && c(v->storage[k], dij) <= 0) k += 1;
                if (k > l) break;
                vector_swap(v, k, l);
            }
            vector_sort_range(v, i, l, c);
            vector_sort_range(v, k, j, c);
        }
    }
}

static void vector_sort(Vector *v, Compare c) {
    if (vector_size(v) > 0) vector_sort_range(v, v->first, v->last - 1, c);
}

// Strengths, strongest first: a smaller number is stronger.
enum {
    ABSOLUTE_STRONGEST = -10000,
    REQUIRED = -800,
    STRONG_PREFERRED = -600,
    PREFERRED = -400,
    STRONG_DEFAULT = -200,
    DEFAULT = 0,
    WEAK_DEFAULT = 500,
    ABSOLUTE_WEAKEST = 10000,
};

static bool stronger(int32_t s, int32_t t) { return s < t; }
static bool weaker(int32_t s, int32_t t) { return s > t; }
static int32_t weakest(int32_t s, int32_t t) { return weaker(t, s) ? t : s; }

typedef enum { FORWARD, BACKWARD, NONE } Direction;
typedef enum { EDIT, STAY, EQUALITY, SCALE } Kind;

typedef struct Constraint Constraint;

typedef struct {
    int32_t value;
    Vector *constraints;
    Constraint *determined_by;
    int32_t mark;
    int32_t walk_strength;
    bool stay;
} Variable;

struct Constraint {
    Kind kind;
    int32_t strength;
    // An edit or stay constraint's variable, and whether it is satisfied.
    Variable *output;
    bool satisfied;
    // An equality or scale constraint's two ends, and which way it runs.
    Variable *v1;
    Variable *v2;
    Direction direction;
    // A scale constraint's other inputs.
    Variable *scale;
    Variable *offset;
};

typedef struct {
    int32_t current_mark;
    Vector *tracked;  // every variable and constraint made, freed at the end
    Vector *variables;
} Planner;

static Variable *variable_new(Planner *p, int32_t value) {
    Variable *v = malloc(sizeof *v);
    *v = (Variable){value, vector_new(2), NULL, 0, ABSOLUTE_WEAKEST, true};
    vector_append(p->variables, v);
    return v;
}

static void variable_remove_constraint(Variable *v, Constraint *c) {
    vector_remove(v->constraints, c);
    if (v->determined_by == c) v->determined_by = NULL;
}

static bool is_input(const Constraint *c) { return c->kind == EDIT; }

static bool is_satisfied(const Constraint *c) {
    if (c->kind == EDIT || c->kind == STAY) return c->satisfied;
    return c->direction != NONE;
}

static void add_to_graph(Constraint *c) {
    switch (c->kind) {
    case EDIT:
    case STAY:
        vector_append(c->output->constraints, c);
        c->satisfied = false;
        break;
    case EQUALITY:
        vector_append(c->v1->constraints, c);
        vector_append(c->v2->constraints, c);
        c->direction = NONE;
        break;
    case SCALE:
        vector_append(c->v1->constraints, c);
        vector_append(c->v2->constraints, c);
        vector_append(c->scale->constraints, c);
        vector_append(c->offset->constraints, c);
        c->direction = NONE;
        break;
    }
}

static void remove_from_graph(Constraint *c) {
    switch (c->kind) {
    case EDIT:
    case STAY:
        variable_remove_constraint(c->output, c);
        c->satisfied = false;
        break;
    case EQUALITY:
        variable_remove_constraint(c->v1, c);
        variable_remove_constraint(c->v2, c);
        c->direction = NONE;
        break;
    case SCALE:
        variable_remove_constraint(c->v1, c);
        variable_remove_constraint(c->v2, c);
        variable_remove_constraint(c->scale, c);
        variable_remove_constraint(c->offset, c);
        c->direction = NONE;
        break;
    }
}

static void choose_method(Constraint *c, int32_t mark) {
    if (c->kind == EDIT || c->kind == STAY) {
        c->satisfied = c->output->mark != mark && stronger(c->strength, c->output->walk_strength);
        return;
    }
    Variable *v1 = c->v1, *v2 = c->v2;
    if (v1->mark == mark) {
        c->direction = v2->mark != mark && stronger(c->strength, v2->walk_strength) ? FORWARD : NONE;
    } else if (v2->mark == mark) {
        c->direction = v1->mark != mark && stronger(c->strength, v1->walk_strength) ? BACKWARD : NONE;
    } else if (weaker(v1->walk_strength, v2->walk_strength)) {
        c->direction = stronger(c->strength, v1->walk_strength) ? BACKWARD : NONE;
    } else {
        c->direction = stronger(c->strength, v2->walk_strength) ? FORWARD : NONE;
    }
}

static void execute(Constraint *c) {
    switch (c->kind) {
    case EDIT:
    case STAY:
        break;
    case EQUALITY:
        if (c->direction == FORWARD) {
            c->v2->value = c->v1->value;
        } else {
            c->v1->value = c->v2->value;
        }
        break;
    case SCALE:
        if (c->direction == FORWARD) {
            c->v2->value = c->v1->value * c->scale->value + c->offset->value;
        } else {
            c->v1->value = (c->v2->value - c->offset->value) / c->scale->value;
        }
        break;
    }
}

static void mark_inputs(Constraint *c, int32_t mark) {
    if (c->kind == EDIT || c->kind == STAY) return;
    if (c->direction == FORWARD) {
        c->v1->mark = mark;
    } else {
        c->v2->mark = mark;
    }
    if (c->kind == SCALE) {
        c->scale->mark = mark;
        c->offset->mark = mark;
    }
}

// Whether every input is known: AWFY's scale constraint asks only of its end,
// as a binary constraint does, not of its scale and offset.
static bool inputs_known(const Constraint *c, int32_t mark) {
    if (c->kind == EDIT || c->kind == STAY) return true;
    const Variable *v = c->direction == FORWARD ? c->v1 : c->v2;
    return v->mark == mark || v->stay || v->determined_by == NULL;
}

static void mark_unsatisfied(Constraint *c) {
    if (c->kind == EDIT || c->kind == STAY) {
        c->satisfied = false;
    } else {
        c->direction = NONE;
    }
}

static Variable *get_output(const Constraint *c) {
    if (c->kind == EDIT || c->kind == STAY) return c->output;
    return c->direction == FORWARD ? c->v2 : c->v1;
}

static void recalculate(Constraint *c) {
    if (c->kind == EDIT || c->kind == STAY) {
        c->output->walk_strength = c->strength;
        c->output->stay = !is_input(c);
        if (c->output->stay) execute(c);
        return;
    }
    Variable *in = c->direction == FORWARD ? c->v1 : c->v2;
    Variable *out = c->direction == FORWARD ? c->v2 : c->v1;
    out->walk_strength = weakest(c->strength, in->walk_strength);
    out->stay = in->stay;
    if (c->kind == SCALE) out->stay = out->stay && c->scale->stay && c->offset->stay;
    if (out->stay) execute(c);
}

static int32_t new_mark(Planner *p) { return ++p->current_mark; }

static void incremental_add(Planner *p, Constraint *c);

static void add_constraints_consuming_to(Variable *v, Vector *coll) {
    Constraint *determining = v->determined_by;
    for (size_t i = 0; i < vector_size(v->constraints); i++) {
        Constraint *c = vector_at(v->constraints, i);
        if (c != determining && is_satisfied(c)) vector_append(coll, c);
    }
}

static int compare_strength(const void *a, const void *b) {
    return stronger(((const Constraint *)a)->strength, ((const Constraint *)b)->strength) ? -1 : 1;
}

static Vector *remove_propagate_from(Variable *out) {
    Vector *unsatisfied = vector_new(0);
    out->determined_by = NULL;
    out->walk_strength = ABSOLUTE_WEAKEST;
    out->stay = true;
    Vector *todo = vector_with(out);
    while (!vector_is_empty(todo)) {
        Variable *v = vector_remove_first(todo);
        for (size_t i = 0; i < vector_size(v->constraints); i++) {
            Constraint *c = vector_at(v->constraints, i);
            if (!is_satisfied(c)) vector_append(unsatisfied, c);
        }
        Constraint *determining = v->determined_by;
        for (size_t i = 0; i < vector_size(v->constraints); i++) {
            Constraint *c = vector_at(v->constraints, i);
            if (c != determining && is_satisfied(c)) {
                recalculate(c);
                vector_append(todo, get_output(c));
            }
        }
    }
    vector_free(todo);
    vector_sort(unsatisfied, compare_strength);
    return unsatisfied;
}

static void incremental_remove(Planner *p, Constraint *c) {
    Variable *out = get_output(c);
    mark_unsatisfied(c);
    remove_from_graph(c);
    Vector *unsatisfied = remove_propagate_from(out);
    for (size_t i = 0; i < vector_size(unsatisfied); i++) incremental_add(p, vector_at(unsatisfied, i));
    vector_free(unsatisfied);
}

static bool add_propagate(Planner *p, Constraint *c, int32_t mark) {
    Vector *todo = vector_with(c);
    while (!vector_is_empty(todo)) {
        Constraint *d = vector_remove_first(todo);
        if (get_output(d)->mark == mark) {
            incremental_remove(p, c);
            vector_free(todo);
            return false;
        }
        recalculate(d);
        add_constraints_consuming_to(get_output(d), todo);
    }
    vector_free(todo);
    return true;
}

static Constraint *satisfy(Planner *p, Constraint *c, int32_t mark) {
    Constraint *overridden = NULL;
    choose_method(c, mark);
    if (is_satisfied(c)) {
        mark_inputs(c, mark);
        Variable *out = get_output(c);
        overridden = out->determined_by;
        if (overridden != NULL) mark_unsatisfied(overridden);
        out->determined_by = c;
        if (!add_propagate(p, c, mark)) {
            fprintf(stderr, "Cycle encountered\n");
            exit(1);
        }
        out->mark = mark;
    } else if (c->strength == REQUIRED) {
        fprintf(stderr, "Could not satisfy a required constraint\n");
        exit(1);
    }
    return overridden;
}

static void incremental_add(Planner *p, Constraint *c) {
    int32_t mark = new_mark(p);
    Constraint *overridden = satisfy(p, c, mark);
    while (overridden != NULL) overridden = satisfy(p, overridden, mark);
}

static Constraint *constraint_new(Planner *p, Constraint c) {
    Constraint *made = malloc(sizeof *made);
    *made = c;
    vector_append(p->tracked, made);
    add_to_graph(made);
    incremental_add(p, made);
    return made;
}

static Constraint *unary(Planner *p, Kind kind, Variable *v, int32_t strength) {
    return constraint_new(p, (Constraint){.kind = kind, .strength = strength, .output = v});
}

static Constraint *equality(Planner *p, Variable *v1, Variable *v2, int32_t strength) {
    return constraint_new(p, (Constraint){
                                 .kind = EQUALITY,
                                 .strength = strength,
                                 .v1 = v1,
                                 .v2 = v2,
                                 .direction = NONE,
                             });
}

static Constraint *scale(Planner *p, Variable *src, Variable *scale, Variable *offset, Variable *dest,
                         int32_t strength) {
    return constraint_new(p, (Constraint){
                                 .kind = SCALE,
                                 .strength = strength,
                                 .v1 = src,
                                 .v2 = dest,
                                 .direction = NONE,
                                 .scale = scale,
                                 .offset = offset,
                             });
}

static void destroy_constraint(Planner *p, Constraint *c) {
    if (is_satisfied(c)) incremental_remove(p, c);
    remove_from_graph(c);
}

static Vector *make_plan(Planner *p, Vector *sources) {
    int32_t mark = new_mark(p);
    Vector *plan = vector_new(15);
    Vector *todo = sources;
    while (!vector_is_empty(todo)) {
        Constraint *c = vector_remove_first(todo);
        if (get_output(c)->mark != mark && inputs_known(c, mark)) {
            vector_append(plan, c);
            get_output(c)->mark = mark;
            add_constraints_consuming_to(get_output(c), todo);
        }
    }
    return plan;
}

static Vector *extract_plan_from_constraints(Planner *p, Vector *constraints) {
    Vector *sources = vector_new(0);
    for (size_t i = 0; i < vector_size(constraints); i++) {
        Constraint *c = vector_at(constraints, i);
        if (is_input(c) && is_satisfied(c)) vector_append(sources, c);
    }
    Vector *plan = make_plan(p, sources);
    vector_free(sources);
    return plan;
}

static void execute_plan(Vector *plan) {
    for (size_t i = 0; i < vector_size(plan); i++) execute(vector_at(plan, i));
}

static void change(Planner *p, Variable *var, int32_t new_value) {
    Constraint *edit = unary(p, EDIT, var, PREFERRED);
    Vector *edits = vector_with(edit);
    Vector *plan = extract_plan_from_constraints(p, edits);
    for (int32_t i = 0; i < 10; i++) {
        var->value = new_value;
        execute_plan(plan);
    }
    destroy_constraint(p, edit);
    vector_free(plan);
    vector_free(edits);
}

static Planner planner_new(void) { return (Planner){1, vector_new(0), vector_new(0)}; }

static void release_all(Planner *p) {
    for (size_t i = 0; i < vector_size(p->tracked); i++) free(vector_at(p->tracked, i));
    for (size_t i = 0; i < vector_size(p->variables); i++) {
        Variable *v = vector_at(p->variables, i);
        vector_free(v->constraints);
        free(v);
    }
    vector_free(p->tracked);
    vector_free(p->variables);
}

static void fail(const char *message) {
    fprintf(stderr, "%s\n", message);
    exit(1);
}

// Returns the marks the planner used.
static int32_t chain_test(int32_t n) {
    Planner planner = planner_new();
    Variable **vars = malloc((n + 1) * sizeof *vars);
    for (int32_t i = 0; i < n + 1; i++) vars[i] = variable_new(&planner, 0);
    for (int32_t i = 0; i < n; i++) equality(&planner, vars[i], vars[i + 1], REQUIRED);
    unary(&planner, STAY, vars[n], STRONG_DEFAULT);

    Constraint *edit = unary(&planner, EDIT, vars[0], PREFERRED);
    Vector *edits = vector_with(edit);
    Vector *plan = extract_plan_from_constraints(&planner, edits);
    vector_free(edits);

    for (int32_t i = 0; i < 100; i++) {
        vars[0]->value = i;
        execute_plan(plan);
        if (vars[n]->value != i) fail("Chain test failed!");
    }
    destroy_constraint(&planner, edit);
    vector_free(plan);
    free(vars);
    release_all(&planner);
    return planner.current_mark;
}

static int32_t projection_test(int32_t n) {
    Planner planner = planner_new();
    Vector *dests = vector_new(0);
    Variable *scale_var = variable_new(&planner, 10);
    Variable *offset = variable_new(&planner, 1000);
    Variable *src = NULL;
    Variable *dst = NULL;
    for (int32_t i = 1; i <= n; i++) {
        src = variable_new(&planner, i);
        dst = variable_new(&planner, i);
        vector_append(dests, dst);
        unary(&planner, STAY, src, DEFAULT);
        scale(&planner, src, scale_var, offset, dst, REQUIRED);
    }

    change(&planner, src, 17);
    if (dst->value != 1170) fail("Projection test 1 failed!");

    change(&planner, dst, 1050);
    if (src->value != 5) fail("Projection test 2 failed!");

    change(&planner, scale_var, 5);
    for (int32_t i = 0; i < n - 1; i++) {
        const Variable *di = vector_at(dests, i);
        if (di->value != (i + 1) * 5 + 1000) fail("Projection test 3 failed!");
    }

    change(&planner, offset, 2000);
    for (int32_t i = 0; i < n - 1; i++) {
        const Variable *di = vector_at(dests, i);
        if (di->value != (i + 1) * 5 + 2000) fail("Projection test 4 failed!");
    }
    vector_free(dests);
    release_all(&planner);
    return planner.current_mark;
}

int main(int argc, char **argv) {
    char *end;
    long n = argc > 1 ? strtol(argv[1], &end, 10) : 0;
    if (n <= 0 || n > INT32_MAX || *end != '\0') {
        fprintf(stderr, "usage: deltablue SIZE\n");
        return 2;
    }
    int32_t chain = chain_test(n);
    int32_t projection = projection_test(n);
    printf("verified\n");
    printf("chain test marks: %d\n", chain);
    printf("projection test marks: %d\n", projection);
    return 0;
}
