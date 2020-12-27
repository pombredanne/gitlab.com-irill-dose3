(lang dune 2.7)
(name dose3)
(version 5.0.1)
(generate_opam_files true)
(package
 (name dose3)
 (depends
  (dune (and :build (>= 1.11)))
  (cppo (and :build (>= 1.6.6)))
  (extlib (>= 1.7.6))
  (camlbz2 (>= 0.6.0))
  (camlzip (>= 1.08))
 )
)
