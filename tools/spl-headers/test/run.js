const assert = require('node:assert/strict');
const path = require('node:path');
const vscode = require('vscode');

// Run only on a disposable copy, never on the student's open course files.
exports.run = async function () {
    const root = vscode.workspace.workspaceFolders[0].uri;
    assert.match(root.path, /\/F103-Check-[\da-f]+\/lesson$/);
    const open = async (file) => {
        const doc = await vscode.workspace.openTextDocument(vscode.Uri.joinPath(root, file));
        await vscode.window.showTextDocument(doc, { preview: false });
        return doc;
    };
    const command = vscode.commands.executeCommand;
    const device = () => command('f103spl.insertDevice');
    const doc = await open('Library/Timer.c');
    assert.equal(doc.getText(), '');
    await device();
    assert.match(doc.getText(), /^#include "stm32f10x.h" +\/\/ Device header\r?\n$/);
    const first = doc.getText();
    await device();
    assert.equal(doc.getText(), first);
    await command('undo');
    assert.equal(doc.getText(), '');
    await device();
    const picked = command('f103spl.insertHeader');
    await new Promise(resolve => setTimeout(resolve, 800));
    await command('workbench.action.acceptSelectedQuickOpenItem');
    await picked;
    assert.match(doc.getText().slice(first.length), /^#include "Delay.h"\r?\n$/);
    const guard = await open('Library/Timer.h');
    await device();
    assert.match(guard.getText(), /#define __TIMER_H\r?\n#include "stm32f10x.h"/);
    for (const file of ['User/main.c', 'Start/stm32f10x.h']) {
        const existing = await open(file);
        const initial = existing.getText();
        await device();
        assert.equal(existing.getText(), initial, path.basename(file));
    }
    console.log('PASS: device include, repeat, undo, project picker, guards, existing and self include');
};
