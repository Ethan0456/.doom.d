;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; enable debug mode
(setq debug-on-error t)

;; Set relative line numbers globally.
;; nil (disabled), relative
(setq display-line-numbers-type 'relative)
(global-display-line-numbers-mode)

;; Set fonts
(setq doom-font (font-spec :family "JetBrains Mono" :size 15 :weight 'normal)
      doom-variable-pitch-font (font-spec :family "JetBrains Mono" :size 13))

;; Set font-lock-level to 4
(setq treesit-font-lock-level 4)

;; Set theme
(setq doom-theme 'doom-nord-aurora)

;; ;; Background window blur
;; (set-frame-parameter nil 'alpha-background 40)
;; (add-to-list 'default-frame-alist '(alpha-background . 100))

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")

;; Useful mapping
(map! :leader
      "j" #'evil-window-next
      "k" #'evil-window-prev
      "d" #'dired-jump
      "D" #'dired)

;; Function to add all the projects from a directory
(defun add-projects-from-dir (&optional dir)
  "Add all projects from the specified directory DIR to Projectile."
  (interactive)
  (let ((dir (file-truename (or dir "~/project-repos")))
        (cached-projects nil))

    (unless (file-directory-p dir)
      (error "Directory %s does not exist" dir))

    ;; Build cached list (normalized)
    (dolist (project (directory-files dir t "^[^.].*" t))
      (when (file-directory-p project)
        (let ((proj (file-truename project)))
          (projectile-add-known-project proj)
          ;; add projects present in projects-dir
          (push proj cached-projects))))

    ;; Compare normalized against known projects
    (dolist (project (mapcar #'file-truename (projectile-known-projects)))
      (unless (member project cached-projects)
        (projectile-remove-known-project project)
        (message project "has been removed")))))

;; Call the function with your project-repos path
(add-projects-from-dir "~/project-repos")

;; Something is wrong with whitespace
(after! whitespace
  (setq whitespace-style
        '(face trailing tabs tab-mark spaces space-mark)))
(add-hook 'after-init-hook #'global-whitespace-mode)

;; enable ultra-scroll-mode
(after! ultra-scroll
  (setq ultra-scroll-mode 1))

(add-hook 'prog-mode-hook 'rainbow-delimiters-mode)

;; Run python-ts along with python mode
(setq major-mode-remap-alist
      '((python-mode . python-ts-mode)))

;; Start lsp with python
(add-hook 'python-ts-mode-hook #'lsp-deferred)

;; Turn off formatter while saving py files
(after! python
  (set-formatter! 'python-mode nil)
  (setq-hook! 'python-mode-hook +format-with nil))

(setq +format-on-save-disabled-modes '(python-mode))
(remove-hook 'before-save-hook #'format-all-buffer) ;; if using format-all
(remove-hook 'before-save-hook #'lsp-format-buffer) ;; if using lsp-mode

(map! :after dired
      :map dired-mode-map
      :localleader
      "f" #'dired-create-empty-file)

;; Lsp watches many files and especially /opt/homebrew
;; leading to slow indexing and speeds, so ignore them
(setq lsp-file-watch-ignored-directories '("/opt/homebrew"))

;; Find venv inside project
(defun find-project-venv-path (&optional dir)
  "Return (NAME . PATH) for the virtualenv in DIR's project."
  (interactive)
  (let* ((root (or (and dir (projectile-project-root dir))
                   (projectile-project-root)))
         (venv-dirs '("venv" ".venv" "env" ".env"))
         (found (seq-find
                 (lambda (d)
                   (file-directory-p (expand-file-name d root)))
                 venv-dirs)))
    (when found
      (cons found (expand-file-name found root)))))

;; ---------------------------
;; Pyright + Lsp
;; ---------------------------

;; Setup python lsp and env for each python project
;; Use existing language tools from "emacs-dev-env-path"
;; And use per-project .venv for dep installation
(defconst emacs-dev-env-path "~/.local/emacs/tools/")

(after! lsp-mode
  (setq lsp-pyright-langserver-command (expand-file-name "pyright" emacs-dev-env-path))
  (setq lsp-ruff-lsp-command (list (expand-file-name "ruff" emacs-dev-env-path) "server"))
  (add-to-list 'lsp-file-watch-ignored-directories "/opt/homebrew"))

;; Disable this to remove weird bug while jumping
;; to func definitions
(after! lsp-ui
  (advice-remove
   'lsp-ui-peek--peek-hide
   '+indent-guides--restore-after-lsp-ui-peek-a))

(after! lsp-pyright
  (setq lsp-pyright-python-executable-cmd "python3"
        lsp-pyright-use-library-code-for-types t
        lsp-pyright-auto-import-completions t
        lsp-enable-file-watchers t
        lsp-file-watch-threshold 10000))

(defun python-project-setup ()
  (when-let ((venv-python (cdr (find-project-venv-path))))
    (setq lsp-pyright-venv-path venv-python)))

(add-hook 'python-ts-mode-hook #'python-project-setup)

(projectile-project-root)

;; TODO: Implement automated mechanism to stop watching/indexing
;;       Python project not currently in use

;; (defun start-python-lsp ()
;;   (interactive)
;;   (pyvenv-activate (expand-file-name (cdr (find-project-venv-path))))
;;   (lsp)
;;   (message "Activated venv in current dir: %s" (cdr (find-project-venv-path))))

;; Detect the active projects by doom workspaces
;; (defun workspace-project-dirs ()
;;   "Return a list of unique Projectile project roots across all Doom workspaces."
;;   (let ((projects '()))
;;     (dolist (ws (+workspace-list-names))
;;       (+workspace-switch ws)
;;       (dolist (buf (buffer-list))
;;         (with-current-buffer buf
;;           (when (and (buffer-file-name)
;;                      (projectile-project-p))
;;             (push (projectile-project-root) projects)))))
;;     (delete-dups projects)))

;; Get active project roots
;; (defun lsp-active-project-roots ()
;;   "Return project roots that have live LSP-managed buffers."
;;   (delete-dups
;;    (mapcar (lambda (buf)
;;              (with-current-buffer buf
;;                (when (lsp-buffer-live-p)
;;                  (when-let ((proj (project-current nil)))
;;                    (project-root proj)))))
;;            (buffer-list))))

;; ;; Remove old projects from lsp session cache
;; ;; to not overwhelm lsp by watching unnecessary files
;; (defun clean-lsp-workspace-watch-list ()
;;   "Keep only active project roots; remove system/stale folders."
;;   (interactive)
;;   (setq active-projects (lsp-active-project-roots))
;;   (setq watched-projects (lsp-session-folders (lsp-session)))

;;   ;; Remove non active lsp projects
;;   (dolist (proj (seq-difference watched-projects active-projects))
;;     (progn (lsp-workspace-folders-remove proj)
;;            (message "Removed %s from lsp workspaces" proj))

;;     ;; TODO: this will be obsolete soon
;;     (lsp-restart-workspace)))

;; (after! projectile
;;   (add-hook 'projectile-after-switch-project-hook #'clean-lsp-workspace-watch-list))


;; ---------------------------

;; Custom compile command that also shows command history
;; Later bind it to Doom's compile command
(defun compile-command-w-history ()
  (interactive)
  (let* ((default (car compile-history))
         (cmd (completing-read
               "Compile command: "
               compile-history
               nil nil nil
               'compile-history
               default)))
    (setq compile-command cmd)
    (compile cmd)))

(map! :leader
      :desc "Compile (Vertico history)"
      "c c" #'compile-command-w-history)

;; Create new project under "project-repos"
(defun create-project ()
  (interactive)
  ;; Create dir under "project-repos"
  (defvar project-repos-dir (expand-file-name "~/project-repos"))
  (let* ((default-directory project-repos-dir)
         (proj-dir (completing-read
                    "New Project Name: "
                    nil nil nil nil nil
                    default-directory)))
    (make-directory proj-dir 1) ;; auto create parent dir
    ;; Refresh projects list
    (add-projects-from-dir)
    ;; Add a readme for easier project selection
    (with-temp-file (expand-file-name "README.md" proj-dir)
      (insert (concat "# " proj-dir "\n")))))

(map! :leader
      :desc "Create new project"
      "p n" #'create-project)

;; Theme toggler
(defconst preferred-light-theme 'doom-nord-light)
(defconst preferred-dark-theme 'doom-nord-aurora)
(defun toggle-theme ()
  (interactive)
  (mapc #'disable-theme custom-enabled-themes)
  (setq doom-theme
        (if (eq doom-theme preferred-light-theme)
            preferred-dark-theme
          preferred-light-theme))
  (load-theme doom-theme t)
  (message "Switched theme to %s" doom-theme))

(map! :leader
      :desc "Toggle theme"
      "t t" #'toggle-theme)

;; Optional Treemacs config
;; (after! treemacs
;;   (setq treemacs-width 30)
;;   (setq treemacs-position 'left)
;;   (setq treemacs-filewatch-mode t)
;;   (setq treemacs-follow-mode t)
;;   (setq treemacs-fringe-indicator-mode t)
;;   (setq treemacs-follow-mode t))
