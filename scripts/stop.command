#!/bin/bash
# 只退出正在运行的待办，不启动应用，也不更改登录项。
/usr/bin/osascript -l JavaScript <<'JXA'
ObjC.import('AppKit')
const running = () => $.NSRunningApplication.runningApplicationsWithBundleIdentifier('org.kurocat.todo')
const apps = running()
for (let i = 0; i < apps.count; i++) apps.objectAtIndex(i).terminate
for (let i = 0; i < 30 && running().count > 0; i++) $.NSThread.sleepForTimeInterval(0.1)
if (running().count > 0) throw new Error('待办清单仍在运行，请从菜单栏退出。')
JXA
