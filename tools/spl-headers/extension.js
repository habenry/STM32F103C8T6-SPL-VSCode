const vscode = require('vscode');
const path = require('node:path');
const fs = require('node:fs');

const device = 'stm32f10x.h';
const includeDirs = ['Start', 'Library', 'User', 'System', 'Hardware'];

function project(editor) {
    const uri = editor?.document.uri;
    if (uri?.scheme !== 'file' || !/\.[ch]$/i.test(uri.path)) return;
    const root = vscode.workspace.getWorkspaceFolder(uri)?.uri.fsPath;
    if (root && fs.existsSync(path.join(root, 'Start', device))) return root;
}

async function chooseHeader(root, current) {
    const items = [];
    for (const dir of includeDirs) {
        const folder = vscode.Uri.file(path.join(root, dir));
        let files;
        try {
            files = await vscode.workspace.fs.readDirectory(folder);
        } catch (error) {
            if (error.code === 'FileNotFound') continue;
            throw error;
        }
        for (const [label, type] of files) {
            if (type === vscode.FileType.File && /\.h$/i.test(label) && label !== current) {
                items.push({ label, description: dir });
            }
        }
    }
    items.sort((a, b) => a.label.localeCompare(b.label));
    const choice = await vscode.window.showQuickPick(items, { placeHolder: '选择要引用的头文件' });
    return choice?.label;
}

async function insert(pick) {
    const editor = vscode.window.activeTextEditor;
    const root = project(editor);
    if (!root) return;
    const doc = editor.document;
    const current = path.basename(doc.fileName);
    const header = pick ? await chooseHeader(root, current) : device;
    if (!header || editor !== vscode.window.activeTextEditor || doc.isClosed) return;
    if (current.toLowerCase() === header.toLowerCase()) {
        vscode.window.setStatusBarMessage('无需引用当前头文件本身', 3000);
        return;
    }

    const source = doc.getText();
    const includes = source.matchAll(/^[ \t]*#[ \t]*include[ \t]*["<]([^">\r\n]+)[">]/gm);
    for (const [, name] of includes) {
        if (name.toLowerCase() === header.toLowerCase()) {
            vscode.window.setStatusBarMessage(`已引用 ${header}，无需重复添加`, 3000);
            return;
        }
    }

    // Preserve the file banner and keep includes inside a conventional header guard.
    const banner = /^(?:\s+|\/\/[^\n]*|\/\*[\s\S]*?\*\/)*/.exec(source)[0];
    const guard = /^#\s*(?:pragma\s+once|ifndef\s+(\w+)[ \t]*\r?\n\s*#\s*define\s+\1\b)[^\n]*(?:\n|$)/.exec(source.slice(banner.length));
    let offset = banner.length + (guard?.[0].length ?? 0);
    if (header !== device) {
        const block = /^(?:[ \t]*#[ \t]*include\b[^\n]*(?:\n|$))*/.exec(source.slice(offset));
        offset += block[0].length;
    }
    const eol = doc.eol === vscode.EndOfLine.CRLF ? '\r\n' : '\n';
    const before = offset && source[offset - 1] !== '\n' ? eol : '';
    const comment = header === device ? '                  // Device header' : '';
    const text = `${before}#include "${header}"${comment}${eol}`;
    const applied = await editor.edit(edit => edit.insert(doc.positionAt(offset), text));
    if (!applied) vscode.window.showWarningMessage('未插入头文件，请检查文件是否可编辑。');
}

function activate(context) {
    const refresh = () => vscode.commands.executeCommand('setContext', 'f103spl.active', !!project(vscode.window.activeTextEditor));
    context.subscriptions.push(
        vscode.window.onDidChangeActiveTextEditor(refresh),
        vscode.workspace.onDidChangeWorkspaceFolders(refresh),
        vscode.commands.registerCommand('f103spl.insertDevice', () => insert(false)),
        vscode.commands.registerCommand('f103spl.insertHeader', () => insert(true))
    );
    return refresh();
}

module.exports = { activate };
