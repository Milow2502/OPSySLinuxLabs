Name:           count-files
Version:        1.0
Release:        1%{?dist}
Summary:        Script to count regular files in /etc
License:        GPL-3.0-or-later
URL:            https://github.com/Milow2502/OPSySLinuxLabs
Source0:        %{name}-%{version}.tar.gz
BuildArch:      noarch
Requires:       bash
Requires:       coreutils
Requires:       findutils

%description
A Bash script that counts the number of regular files
in the /etc directory, excluding directories and symbolic links.
The package also ships a manual page.

%prep
%setup -q

%install
mkdir -p %{buildroot}%{_bindir}
mkdir -p %{buildroot}%{_mandir}/man1
install -m 755 count_files.sh %{buildroot}%{_bindir}/count_files
install -m 644 count_files.1 %{buildroot}%{_mandir}/man1/count_files.1

%post
echo "count-files installed to %{_bindir}/count_files"
echo "usage: count_files   (manual: man count_files)"

%files
%{_bindir}/count_files
%{_mandir}/man1/count_files.1*

%changelog
* Fri Dec 04 2026 Serhiienko Oleksii Pi-242 <milow25022006@gmail.com> - 1.0-1
- Initial package release
