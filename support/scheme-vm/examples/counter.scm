(define (make-step delta)
  (lambda (x) (+ x delta)))

(define (iterate step n value)
  (if (= n 0)
      value
      (iterate step (- n 1) (step value))))

(let ((next (make-step 3)))
  (iterate next 14 0))
