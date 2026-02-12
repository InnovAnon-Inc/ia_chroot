#! /usr/bin/env python
# cython: language_level=3
# distutils: language=c++

import ast
from contextlib  import ExitStack, contextmanager
from dataclasses import dataclass
import dis
import hashlib
import importlib
import inspect
from io          import StringIO
import logging
import multiprocessing
import os
from pathlib     import Path
import platform
import re
import shlex
import shutil
import socket
import subprocess
from subprocess  import Popen
import sys
import sysconfig
import time
import tomllib
from types       import *
from typing      import *

def ischroot()->bool|None:
    results    :List[bool|None] = [
            check_chroot_inode(),
            check_chroot_files(),
            #check_schroot_env(),
    ]
    if all(results):
        return True
    if all(result is False for result in results):
        return False
    return None

def check_chroot_inode()->bool|None:
    try:
        root_inode:int = (os.stat('/')).st_ino      # Get the inode of the root directory
    except (FileNotFoundError, PermissionError,) as e:
        logging.error(e)
        return None                                                # Unable to determine

    if root_inode != 2:                                            # Check if the inode is 2 (common for real root filesystems)
        logging.info('check_chroot_inode() ==> True')
        return True                                                # May indicate a chroot environment
    logging.info('check_chroot_inode() ==> False')
    return False                                               # May not be in a chroot

def check_chroot_files()->bool|None:
    try:
        islink  :bool = os.path.islink('/proc/1/root') # Check if /proc/1/root exists and is a symbolic link to /
        if not islink:
            logging.info('not a link: /proc/1/root', )
            return False                                           # Does not suggest chroot
        realpath:str = os.path.realpath('/proc/1/root')
        if realpath != '/':
            logging.info('check_chroot_files() ==> True')
            return True                                            # Suggests chroot
        logging.info('chech_chroot_files() ==> False')
        return False                                           # Does not suggest chroot
    except (FileNotFoundError, PermissionError,) as e:
        logging.error(e)
        return None                                                # Unable to determine

def check_schroot_env()->bool:
    if 'debian_chroot' in os.environ:
        logging.info('check_schroot_env() ==> True')
        return True                                                # Likely in a schroot environment
    logging.info('check_schroot_env() ==> False')
    return False                                               # Not in a schroot environment

