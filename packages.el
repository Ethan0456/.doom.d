;; -*- no-byte-compile: t; -*-
;;; $DOOMDIR/packages.el

;; Not needed rn
;; (package! copilot
;;   :recipe (:host github :repo "copilot-emacs/copilot.el" :files ("*.el")))

;; Don't know where used
(package! autothemer)

(package! ultra-scroll
  :recipe (:host github :repo "jdtsmith/ultra-scroll" :files ("*.el")))

(package! ef-themes)
(package! moe-theme)
(package! kaolin-themes)
(package! rainbow-delimiters)

(package! toml)

(package! uv
  :recipe (:host github :repo "ethan0456/uv.el" :files ("*.el")))

;; Treesitter
(package! tree-sitter)
(package! tree-sitter-langs)

;; python lsp
(package! lsp-pyright)

;;; packages.el ends here
