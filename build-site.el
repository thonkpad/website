(require 'ox-publish)

(setq org-html-validation-link nil)

(setq org-publish-project-alist
      (list
       (list "website"
             :recursive t
             :base-directory "./content"
             :publishing-directory "./public"
             :publishing-function 'org-html-publish-to-html
             :with-author nil
             :with-creator t
             :with-toc nil
             :section-numbers nil
             :time-stamp-file nil)))

(org-publish-all t)

(message "Build complete")
