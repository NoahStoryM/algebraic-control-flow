#lang acf/scribble

@title[#:tag "05:6-append"]{把两种情形并起来}

@racket[append-map] 把一张张列表接成一张。接好以后，还看得出原来是在哪里接上的吗？

@section[#:tag "05:equation"]{用关系写出 appendᵒ}

只接两张，用 @racket[append] 就够了：

@(define ev-append (make-acf-eval))
@examples[#:eval ev-append #:hidden
(require racket/control)
(define ∘ compose)
(define (choose p*) (shift k (append-map k p*)))
(define-syntax-rule (amb e ...) ((choose (list (λ () e) ...))))
(define-syntax-rule (for/amb clauses body ...) ((choose (for/list clauses (λ () body ...)))))
(define-syntax-rule (in-amb e) (reset (list e)))
(define (between lo hi) (for/amb ([n (inclusive-range lo hi)]) n))
(define (check ok?) (unless ok? (amb)))
(define ∘ℬ ∘)
(define (list->amb v*) (for/amb ([v (in-list v*)]) v))
(struct var ([name : Symbol]) #:type-name Var #:transparent)
(define-type Literal (∪ Boolean Number Char Bytes String Keyword Null Symbol))
(define-type Data (∪ Literal (Pair Data Data)))
(define (var=? u v) (eq? u v))
(define empty-s '())
(define (ext-s x t s) (cons (cons x t) s))
(define (walk t s)
  (define p (and (var? t) (assq t s)))
  (if p (walk (cdr p) s) t))
(define (unify u v s)
  (let ([u (walk u s)] [v (walk v s)])
    (cond
      [(and (var? u) (var? v) (var=? u v)) s]
      [(var? u) (ext-s u v s)]
      [(var? v) (ext-s v u s)]
      [(equal? u v) s]
      [else (amb)])))
(define (value-of t s)
  (let ([t (walk t s)])
    (if (var? t)
        (error 'value-of "~a 的值还不知道" (var-name t))
        t)))
(define (⊤ s) s)
(define (⊥ s) (amb))
(define ((∨ . g*) s) ((list->amb g*) s))
(define (∧ . g*) (apply ∘ℬ (reverse g*)))
(define-syntax-rule (∃ (x ...) g)
  (λ (s) (let ([x (var 'x)] ...) (g s))))
(define ((≡ u v) s) (unify u v s))
(define-syntax-rule (run* (x ...) g)
  (let ([x (var 'x)] ...)
    (in-amb
     (let ([s (g empty-s)])
       (list (value-of x s) ...)))))]
@examples[#:eval ev-append #:hidden
(define (((function->relation f) . t*) s)
  (define-values (in* out*) (split-at-right t* 1))
  (unify (car out*) (apply f (for/list ([t in*]) (value-of t s))) s))]
@examples[#:eval ev-append #:label #f
(append '()      '(1 2 3))
(append '(1)     '(2 3))
(append '(1 2)   '(3))
(append '(1 2 3) '())]

四次调用，结果一模一样。原来在哪里接上的，看不出来了。可要是问，哪两张列表接起来会得到 @racket['(1 2 3)]？

@examples[#:eval ev-append #:label #f
(eval:error (run* (x y) ((function->relation append) x y '(1 2 3))))]

@racket[append] 还没用上，@racket[value-of] 就来问我们 @racket[x] 的值了。可我们来问的，正是 @racket[x] 和 @racket[y] 的值。

把四次调用各自的两个参数，连同交出的结果，写成一张三列的@tech{表}：

@racketblock[
'((()      (1 2 3) (1 2 3))
  ((1)     (2 3)   (1 2 3))
  ((1 2)   (3)     (1 2 3))
  ((1 2 3) ()      (1 2 3)))]

第一行，左边一张列表是空的，右边那张原样出现在第三列。往下三行，每行都有两个 @racket[1]，一个在第一列的开头，一个在第三列的开头。把这两个 @racket[1] 一起抹掉：

@racketblock[
'((()    (2 3) (2 3))
  ((2)   (3)   (2 3))
  ((2 3) ()    (2 3)))]

恰好是 @racket['(2 3)] 的全部拆法。反过来，@racket['(2 3)] 随便怎么拆，往第一列和第三列的开头各添一个 @racket[1]，就得到了 @racket['(1 2 3)] 的一种拆法。只有最上面那一行没法这样得到，它的第一列是空的。

把三列叫作 @racket[l]、@racket[t]、@racket[out]。第一行的样子已经写得出了：

@racketblock[
(∧ (≡ l '()) (≡ t out))]

换一张列表，开头未必是 @racket[1]。可只要第一列不空，第一列和第三列就得以同一个元素开头。用同一个@tech{未知项} @racket[a]：

@racketblock[
(≡ l (cons a d))
(≡ out (cons a res))]

@racket[d] 与 @racket[res] 是抹去 @racket[a] 以后剩下的两张列表。可 @racket[(cons a d)] 是个什么样的@tech{项}？它自己是个序对，算不上 @racket[Var]，里面却装着两个@tech{未知项}，也算不上 @racket[Data]。原来的 @racket[(∪ Data Var)] 把这两种情形分得太开了。让序对的两半也各自是一个@tech{项}：

@examples[#:eval ev-append #:no-result
(define-type Term (∪ Literal Var (Pair Term Term)))]

@racket[l] 要是 @racket['(1 2)]，头一条等式应该告诉我们，@racket[a] 是 @racket[1]，@racket[d] 是 @racket['(2)]。试一试：

@examples[#:eval ev-append #:label #f
(define a (var 'a))
(define b (var 'b))
(define d (var 'd))
(in-amb (unify '(1 2) (cons a d) empty-s))]

连一张@tech{代换}也没有。@racket[unify] 看见两个序对，两边都不是@tech{未知项}，就交给 @racket[equal?]。@racket[1] 和 @racket[a] 当然不相等。可要是把这两样单独交给 @racket[unify] 呢？

@examples[#:eval ev-append #:label #f
(in-amb (unify 1 a empty-s))]

这一来就有了 @racket[a] 的值。两个序对要相等，两个 @racket[car] 得相等，两个 @racket[cdr] 也得相等。先拿两个 @racket[car] 去@tech{合一}，得到的@tech{代换}交给两个 @racket[cdr] 接着用。两处要是碰巧用到同一个 @racket[a]，后一次就知道前一次给它定了什么值：

@examples[#:eval ev-append #:no-result
(: unify (→ Term Term Substitution Substitution))
(define (unify u v s)
  (let ([u (walk u s)] [v (walk v s)])
    (cond
      [(and (var? u) (var? v) (var=? u v)) s]
      [(var? u) (ext-s u v s)]
      [(var? v) (ext-s v u s)]
      [(and (pair? u) (pair? v))
       (unify (cdr u) (cdr v) (unify (car u) (car v) s))]
      [(equal? u v) s]
      [else (amb)])))]

再试一次。这回把空位也换几个地方：

@examples[#:eval ev-append #:label #f
(in-amb (unify '(1 2) (cons a d) empty-s))
(in-amb (unify (list a 2) (list 1 b) empty-s))
(in-amb (unify (list a a) '(1 2) empty-s))]

第一例像 @racket[match-λ]，给一个值，拿一个模式去配。第二例里，哪边是模式，哪边是值？@racket[1] 由右边交给左边，@racket[2] 由左边交给右边。@tech{合一}像是双向的模式匹配。第三例的两个空位各自都配得上，合在一起却配不上，头一个 @racket[a] 已经替第二个选了 @racket[1]。

现在，抹去两个表头以后，三列依次是 @racket[d]、@racket[t]、@racket[res]。要在这三列之间写下的，正是我们正在写的那个@tech{关系}。叫它 @racket[appendᵒ]，最后一行就有了着落：

@examples[#:eval ev-append #:no-result
(define (appendᵒ l t out)
  (∨ (∧ (≡ l '()) (≡ t out))
     (∃ (a d res)
       (∧ (≡ l (cons a d))
          (≡ out (cons a res))
          (appendᵒ d t res)))))]

两个分支由 @racket[∨] 并起来。第二支的三个@tech{未知项}只在这一支里用，写在 @racket[∃] 后面。这里的 @racket[∃] 还帮了一个忙。@racket[∨] 是个普通函数，两支都要先算出来才能交给它。要是算第二支就得调用 @racket[appendᵒ]，为了这次调用又得算出它的第二支，连一个@tech{目标}也造不完。展开 @racket[∃]，交给 @racket[∨] 的是一个 @racket[(λ (s) ...)]，递归调用还在 @racket[λ] 里面，等这一支收到@tech{代换}才做。

先拿它当 @racket[append] 用，试试表里的第三行：

@examples[#:eval ev-append #:label #f
(run* (z) (appendᵒ '(1 2) '(3) z))]

@racket[1] 到哪里去了？

@racket[(≡ l (cons a d))] 已经把 @racket[a] 和 @racket[1] 记在了一起。紧接着，@racket[(≡ out (cons a res))] 又把 @racket[z] 和 @racket[(cons a res)] 记在了一起。顺着 @racket[z] 查，查到序对，@racket[walk] 就停了。要看见 @racket[1]，还得拿起序对里的 @racket[a] 再查一次。另一半 @racket[res] 查出来又是个序对。

@racket[value-of] 也得进到序对里面去：

@examples[#:eval ev-append #:no-result
(: value-of (→ Term Substitution Data))
(define (value-of t s)
  (let ([t (walk t s)])
    (cond
      [(var? t) (error 'value-of "~a 的值还不知道" (var-name t))]
      [(pair? t) (cons (value-of (car t) s) (value-of (cdr t) s))]
      [else t])))]

这次再问：

@examples[#:eval ev-append #:label #f
(run* (z) (appendᵒ '(1 2) '(3) z))]

把这一行的前两列遮住，只给第三列。开头没问成的那一句，现在可以问了：

@examples[#:eval ev-append #:label #f
(run* (x y) (appendᵒ x y '(1 2 3)))]

四行都在。再看那两个 @racket[1]。正着问，@racket[l] 的表头替 @racket[a] 定下了 @racket[1]，@racket[out] 从 @racket[a] 那里读到它。倒着问，第一条等式只给 @racket[l] 安了个还不知道是什么的表头，到了第二条等式，才由 @racket[out] 替它定下 @racket[1]。两条等式的先后没换，@racket[1] 走的方向却倒过来了。

每多走一次第二支，第一列就多得一个元素，两张列表相接的地方就往右挪一格。走到 @racket[out] 是空表时，第二条等式再也配不上了。正着问，拦住这一支的是 @racket[l]，倒着问，拦住它的是 @racket[out]。

@section[#:tag "05:reify"]{未定下来的答案}

再取表里的第二行。这回只留下第一列：

@examples[#:eval ev-append #:label #f
(eval:error (run* (x y) (appendᵒ '(1) x y)))]

又是 @racket[value-of]。这回它要的是 @racket[res] 的值。我们只问了 @racket[x] 和 @racket[y]，怎么问到 @racket[appendᵒ] 里面去了？

@racket[l] 是 @racket['(1)]，去掉表头就空了。递归调用是 @racket[(appendᵒ '() x res)]，走第一支，留下 @racket[(≡ x res)]。顺着 @racket[x] 找过去，果然是 @racket[res]。

开头那一次，@racket[append] 等着用 @racket[x]，还没来得及算。这一次，@racket[appendᵒ] 走到哪儿了？

把 @racket[x] 的值给它，不过把这条等式写在 @racket[appendᵒ] @emph{后面}：

@examples[#:eval ev-append #:label #f
(run* (x y) (∧ (appendᵒ '(1) x y) (≡ x '(2 3))))
(run* (x y) (∧ (appendᵒ '(1) x y) (≡ x '())))]

要是 @racket[appendᵒ] 没有交出@tech{代换}，后面这条等式根本轮不到运行。两次都是走到这条等式才给 @racket[x] 定了值，添上的等式里只字未提 @racket[y]，@racket[y] 却跟着变了。原来在 @racket[x] 还没有值的时候，关于 @racket[y]，已经有件事定下来了。

去掉后来添的等式。读答案时，顺着@tech{代换}能查多远就查多远，查到还自由的@tech{未知项}，就留在那里。@racket[walk] 本来就这样做，只差进到序对里面去：

@examples[#:eval ev-append #:no-result
(: walk* (→ Term Substitution Term))
(define (walk* t s)
  (let ([t (walk t s)])
    (if (pair? t) (cons (walk* (car t) s) (walk* (cdr t) s)) t)))]

把 @racket[x] 和 @racket[y] 放在一起读：

@examples[#:eval ev-append #:label #f
(let ([x (var 'x)] [y (var 'y)])
  (in-amb (walk* (list x y) ((appendᵒ '(1) x y) empty-s))))]

两处印出来的都是 @racket[(var 'res)]。第二列的表尾就是第一列。把第一列填成 @racket['(2 3)]，第二列就是 @racket['(1 2 3)]。填成 @racket['()]，第二列就是 @racket['(1)]。刚才两次运行得到的两行，在这里占了同一行。

要是两列填成一样的呢？

@racketblock[
(∧ (appendᵒ '(1) x y) (≡ x y))]

在一张有限的列表前面添上一个 @racket[1]，长度就多了一，没有这样的列表。可把 @racket[y] 换成 @racket[(cons 1 x)]，最后一条等式就成了：

@racketblock[
(≡ x (cons 1 x))]

@racket[unify] 见左边的 @racket[x] 还自由，会把这条等式记进@tech{代换}。再用 @racket[walk*] 读 @racket[x]，读出一个 @racket[1]，表尾又是 @racket[x]。再读，又是一个 @racket[1]。光是读这一行就读不完。

@racket[x] 不能是自己的表尾，也不能藏在自己的表头里。我们要的是有限的@tech{项}。把 @racket[x] 和 @racket[t] 记在一起以前，得查查 @racket[t] 里面有没有 @racket[x]。哪怕 @racket[t] 里写的是另一个名字，顺着已有的@tech{代换}查下去，也可能找到 @racket[x]：

@examples[#:eval ev-append #:no-result
(: occurs? (→ Var Term Substitution Boolean))
(define (occurs? x t s)
  (let ([t (walk t s)])
    (cond
      [(var? t) (var=? x t)]
      [(pair? t) (or (occurs? x (car t) s) (occurs? x (cdr t) s))]
      [else #f])))

(: ext-s (→ Var Term Substitution Substitution))
(define (ext-s x t s)
  (when (occurs? x t s) (amb))
  (cons (cons x t) s))]

再问一次。把两列写成同一个名字，连最后那条等式也省了：

@examples[#:eval ev-append #:label #f
(let ([x (var 'x)])
  (in-amb ((≡ x (cons 1 x)) empty-s)))
(run* (x) (appendᵒ '(1) x x))]

这回一行也没有。

回到那条有答案的支路。说「第二列的表尾就是第一列」，凭的是两处的 @racket[x] 是同一个@tech{未知项}。光凭印出来的名字，看得出这一点吗？

@examples[#:eval ev-append #:label #f
(list a a)
(list a (var 'a))]

两行印出来一样。要是把空位填上，头一行只能填两个相同的值，第二行却可以填两个不同的值。

不妨重新起名。读到的头一个@tech{未知项}叫 @tt{_.0}，下一个新见到的叫 @tt{_.1}。再遇到已经起过名字的，查出旧名字来用。

这张记着谁叫什么的表，键是@tech{未知项}，值是符号，正好又是一张@tech{代换}。起名字用 @racket[ext-s]，查名字用 @racket[walk]，连下一个名字该编几号，数数表里有几条记录就知道了：

@examples[#:eval ev-append #:no-result
(: size-s (→ Substitution Natural))
(define (size-s s) (length s))

(: reify-name (→ Natural Symbol))
(define (reify-name n)
  (string->symbol (format "_.~a" n)))

(: reify-s (→ Term Substitution Substitution))
(define (reify-s v r)
  (let ([v (walk v r)])
    (cond
      [(var? v) (ext-s v (reify-name (size-s r)) r)]
      [(pair? v) (reify-s (cdr v) (reify-s (car v) r))]
      [else r])))

(: reify (→ Term (→ Substitution Term)))
(define ((reify v) s)
  (let* ([v (walk* v s)]
         [r (reify-s v empty-s)])
    (walk* v r)))]

@racket[reify] 里两次用到 @racket[walk*]。头一次拿着求解得来的 @racket[s]，把能填的空位都填上。第二次拿着刚编好的 @racket[r]，把余下的空位换成名字。刚才那两行，终于分得清了：

@examples[#:eval ev-append #:label #f
((reify (list a a)) empty-s)
((reify (list a (var 'a))) empty-s)]

两列要是分开编号，每一列的头一个都叫 @tt{_.0}，又分不清了。把要求的几列合成一行，交给同一个 @racket[reify]：

@examples[#:eval ev-append #:label #f
(let ([x (var 'x)] [y (var 'y)])
  (in-amb ((reify (list x y)) ((appendᵒ '(1) x y) empty-s))))
(let ([x (var 'x)] [y (var 'y)])
  (in-amb ((reify (list x y)) ((≡ x y) empty-s))))]

第一行里，@tt{_.0} 在点的右边又出现了一次。第二行里，两个 @tt{_.0} 并排站着。@racket[(≡ x y)] 说的本来就只有这一件事，两个位置填什么都行，得填一样的。

@racket[value-of] 还要留给 @racket[function->relation]。要真去调用 @racket[append]，确实得先拿到它的两个实参。至于我们问的两个位置，只知道它们相等，也已经是一个答案。

@section[#:tag "05:minikanren"]{语法糖与内核}

每问一次，都要造出@tech{未知项}，拿空的@tech{代换}去运行@tech{目标}，再把同一行的几个@tech{未知项}放进一张列表。原来的 @racket[run*] 已经替我们做了这些事里的大半。把读答案的那一步换成 @racket[reify]，几条条件并排写就算@tech{合取}，再给它添一个参数，写明要几行。要全部就写 @racket[#f]。

@racket[appendᵒ] 里也有两处 @racket[∧] 可以省。@racket[∃] 造出几个@tech{未知项}，跟在后面的条件要一起成立。@racket[∨] 分成几支，每一支里的条件也要一起成立。把 @racket[∧] 包进去，前一种写作 @racket[fresh]，后一种写作 @racket[condᵉ]。

@margin-note{本章的 @racket[in-amb] 会先收齐有限搜索的全部答案，@racket[run] 再取前 @racket[n] 行；在@xref["05:appendix"]{附录}的完整库里，@racket[run*] 定义为 @racket[(run #f (x ...) g ...)]。}

@examples[#:eval ev-append #:no-result
(define-syntax-rule (run n (x ...) g ...)
  (let ([limit n])
    (let ([x (var 'x)] ...)
      (define ans*
        (in-amb ((reify (list x ...)) ((∧ g ...) empty-s))))
      (if limit (take ans* (min limit (length ans*))) ans*))))

(define-syntax-rule (fresh (x ...) g ...)
  (∃ (x ...) (∧ g ...)))

(define-syntax-rule (condᵉ [g ...] ...)
  (∨ (∧ g ...) ...))

(: succeed Goal)
(: fail Goal)
(define succeed ⊤)
(define fail ⊥)]

@racket[cond] 找到一支就停，@racket[condᵉ] 的上标 ᵉ 取自 @italic{every}，每一支都要试。把 @racket[appendᵒ] 改用这套写法：

@examples[#:eval ev-append #:label #f
(define (appendᵒ l t out)
  (condᵉ
    [(≡ l '()) (≡ t out)]
    [(fresh (a d res)
       (≡ l (cons a d))
       (≡ out (cons a res))
       (appendᵒ d t res))]))

(run 2 (x y) (appendᵒ x y '(1 2 3)))
(run #f (x y) (appendᵒ x y '(1 2 3)))
(run #f (x y) (appendᵒ '(1) x y))]

开头用四对参数问了四次 @racket[append]，得到同一个结果。现在拿这一个结果问一次 @racket[appendᵒ]，四对参数都找回来了。

最后一次查询只得了一行。要是把 @tt{_.0} 依次填成空表、一个元素的列表、两个元素的列表，光是长度就有无穷多种。我们说这一章只做有限的搜索，这里走通了多少条时间线？

@racket[l] 是 @racket['(1)]，只能走第二支。去掉 @racket[1]，@racket[l] 是空表，只能走第一支。走通的时间线只有一条。从头到尾，没有一次 @racket[amb] 要在那无穷多张列表中挑一张。

@xref["05:search"]{「遍历搜索」}里，三条边都取到了值，才轮到 @racket[pyth?] 来检查。这里，@racket[x] 还没取值，我们已经可以把这一行交出去了。

这样写程序，叫作@defterm[#:en "relational programming"]{关系式编程}，是@defterm[#:en "logic programming"]{逻辑式编程}的一支。我们为此写出的这几十行程序，已经是一个极小的 miniKanren 实现。

@margin-note{和常见的流式实现相比，这里的@tech{未知项}按身份区分而不编号，搜索按深度优先一次性收齐，交出答案的顺序因此可能不同。}

在 miniKanren 里，@tech{未知项}叫作@defterm[#:en "logic variable"]{逻辑变量}。剥去 @racket[run]、@racket[fresh] 和 @racket[condᵉ] 这层写法，底下的 @racket[≡]、@racket[∧]、@racket[∨]、@racket[∃]、@racket[⊤] 和 @racket[⊥]，就是 microKanren 那个小内核的几样东西。在 miniKanren 里常写作 @racket[==]、@racket[conj]、@racket[disj]、@racket[fresh]、@racket[succeed] 和 @racket[fail]。

@racket[∧] 与 @racket[∨] 各有一个@tech{单位}，@racket[∧] 靠的是总能走通的 @racket[succeed]，@racket[∨] 靠的是总也走不通的 @racket[fail]。@tech{二元关系}的复合 @racket[∘ᵒ] 也有一个@tech{单位}，就是刚才把两列填成一样的 @racket[≡]。@racket[succeed] 把收到的@tech{代换}原样交回，@racket[≡] 却可能添上一条等式。

常见的实现里，一个@tech{目标}交出一串@tech{代换}，用流把它们接起来、并起来。倒着问 @racket[(appendᵒ x y '(1 2 3))]，@racket[condᵉ] 的两支都能交出@tech{代换}。头一支已经交出了一种拆法，谁还记得要去试第二支？

展开 @racket[condᵉ] 是 @racket[∨]，展开 @racket[∨]，又见到了 @racket[list->amb]。一支里的几步由 @racket[∧] 接起来，用的是 ℬ 里的复合。@racket[list->amb] 用 @racket[for/amb] 从两支里选一支。再往下找，@racket[choose] 里还有这么一行：

@racketblock[
(shift k (append-map k p*))]

@racket[k] 拿到头一个备选，交出一张只有一行的列表。拿到第二个，交出其余三行。我们问的是一张列表怎样拆成两张。把两张答案列表接成一张的，还是开头那个 @racket[append-map]。
