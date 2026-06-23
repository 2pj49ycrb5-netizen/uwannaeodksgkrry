const fs = require("fs");
const csv = require("csv-parser");
const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");

const serviceAccount = require("./serviceAccountKey.json");

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();
const csvFilePath = "./schools.csv";

function makeDocId(name) {
  return name
    .toString()
    .trim()
    .replace(/[.#$/[\]]/g, "_")
    .replace(/\s+/g, "_");
}

async function uploadSchools() {
  if (!fs.existsSync(csvFilePath)) {
    console.error("schools.csv 파일이 없습니다.");
    console.error("현재 폴더에 schools.csv를 넣은 뒤 다시 실행하세요.");
    process.exit(1);
  }

  const rows = [];

  fs.createReadStream(csvFilePath)
    .pipe(csv())
    .on("data", (row) => rows.push(row))
    .on("end", async () => {
      console.log(`CSV에서 ${rows.length}개 학교를 읽었습니다.`);

      for (const row of rows) {
        const schoolName = row.name || row.schoolName || row["학교명"];

        if (!schoolName) {
          console.log("학교명이 없는 행은 건너뜀:", row);
          continue;
        }

        const id = makeDocId(schoolName);

        await db.collection("schools").doc(id).set({
          ...row,
          name: schoolName,
          updatedAt: FieldValue.serverTimestamp(),
        });

        console.log(`업로드 완료: ${schoolName}`);
      }

      console.log("전체 업로드 완료");
      process.exit(0);
    })
    .on("error", (error) => {
      console.error("CSV 읽기 오류:", error);
      process.exit(1);
    });
}

uploadSchools();
