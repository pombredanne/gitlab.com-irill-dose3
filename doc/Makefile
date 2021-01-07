SUBDIRS = manpages debcheck.primer apt-external-solvers.primer
SHELL=/bin/bash

all: pages
	@for subdir in $(SUBDIRS); do \
	  $(MAKE) -C $$subdir; \
	done

clean:
	@for subdir in $(SUBDIRS); do \
	  $(MAKE) -C $$subdir clean; \
	done

pages:
	$(MAKE) -C rtd
