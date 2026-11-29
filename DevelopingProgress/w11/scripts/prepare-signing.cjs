const fs = require('node:fs');
const path = require('node:path');

// DevEco may generate material without associating it with the default product.
const [projectRoot, devEcoHome] = process.argv.slice(2);
const parserPaths = [
  path.join(devEcoHome, 'tools/hvigor/hvigor-ohos-plugin/node_modules/json5'),
  path.join(devEcoHome, 'sdk/default/openharmony/ets/build-tools/ets-loader/node_modules/json5')
];
const parser = parserPaths.find(candidate => fs.existsSync(path.join(candidate, 'package.json')));
if (!parser) { throw new Error('DevEco SDK JSON5 parser unavailable'); }
const JSON5 = require(parser);
const file = path.join(projectRoot, 'build-profile.json5');
const source = fs.readFileSync(file, 'utf8');
const config = JSON5.parse(source);
const product = (config.app.products || []).find(item => item.name === 'default');
const signing = (config.app.signingConfigs || []).find(item => item.name === 'default');
if (!product || product.signingConfig || !signing) { process.exit(0); }
if (signing.type !== 'HarmonyOS' || !signing.material) {
  throw new Error('请在 DevEco 中完成 HarmonyOS 自动签名配置');
}
for (const field of ['storeFile', 'profile', 'certpath']) {
  const value = signing.material[field];
  if (!value || !fs.existsSync(path.resolve(projectRoot, value))) {
    throw new Error('签名文件不完整，请在 DevEco 中重新生成');
  }
}
product.signingConfig = signing.name;
fs.writeFileSync(file, JSON.stringify(config, null, 2) + '\n', 'utf8');
console.log('已将默认构建关联到已有的 HarmonyOS 签名配置');
