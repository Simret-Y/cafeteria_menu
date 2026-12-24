const fs = require("fs");
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require("@firebase/rules-unit-testing");
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteField,
} = require("firebase/firestore");

const PROJECT_ID = "cafeteria-rules-test";

let testEnv;

const baseOrder = {
  userId: "customer-1",
  customerName: "Customer One",
  status: "pending",
  totalAmount: 500,
  items: [{ menuItemId: "meal-1", quantity: 1 }],
  updatedAt: "2026-12-23T00:00:00Z",
};

async function seedProfiles() {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, "users/customer-1"), {
      role: "customer",
      displayName: "Customer One",
      email: "customer@example.com",
    });
    await setDoc(doc(db, "users/staff-1"), {
      role: "staff",
      displayName: "Staff One",
      email: "staff@example.com",
    });
    await setDoc(doc(db, "users/manager-1"), {
      role: "manager",
      displayName: "Manager One",
      email: "manager@example.com",
    });
  });
}

async function seedOrder() {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), "orders/order-1"), baseOrder);
  });
}

describe("Cafeteria Firestore order update rules", function () {
  before(async function () {
    testEnv = await initializeTestEnvironment({
      projectId: PROJECT_ID,
      firestore: {
        rules: fs.readFileSync("firestore.rules", "utf8"),
      },
    });
  });

  beforeEach(async function () {
    await testEnv.clearFirestore();
    await seedProfiles();
  });

  after(async function () {
    await testEnv.cleanup();
  });

  it("allows staff to update a valid order status", async function () {
    await seedOrder();
    const staffDb = testEnv.authenticatedContext("staff-1").firestore();
    await assertSucceeds(
      updateDoc(doc(staffDb, "orders/order-1"), {
        status: "accepted",
        updatedAt: "2026-12-23T01:00:00Z",
      })
    );
  });

  it("does not allow staff to modify order totals", async function () {
    await seedOrder();
    const staffDb = testEnv.authenticatedContext("staff-1").firestore();
    await assertFails(
      updateDoc(doc(staffDb, "orders/order-1"), {
        status: "accepted",
        updatedAt: "2026-12-23T01:00:00Z",
        totalAmount: 1,
      })
    );
  });

  it("does not allow staff to modify order items or customer identity", async function () {
    await seedOrder();
    const staffDb = testEnv.authenticatedContext("staff-1").firestore();
    await assertFails(
      updateDoc(doc(staffDb, "orders/order-1"), {
        status: "accepted",
        items: [{ menuItemId: "meal-2", quantity: 2 }],
      })
    );
    await assertFails(
      updateDoc(doc(staffDb, "orders/order-1"), {
        status: "accepted",
        userId: "customer-2",
      })
    );
  });

  it("does not allow staff invalid status transitions", async function () {
    await seedOrder();
    const staffDb = testEnv.authenticatedContext("staff-1").firestore();
    await assertFails(
      updateDoc(doc(staffDb, "orders/order-1"), {
        status: "completed",
        updatedAt: "2026-12-23T01:00:00Z",
      })
    );
  });

  it("does not allow staff to add or remove order fields", async function () {
    await seedOrder();
    const staffDb = testEnv.authenticatedContext("staff-1").firestore();
    await assertFails(
      updateDoc(doc(staffDb, "orders/order-1"), {
        status: "accepted",
        deliveryAddress: "123 Main Street",
      })
    );
  });

  it("does not allow staff to remove an existing order field", async function () {
    await seedOrder();
    const staffDb = testEnv.authenticatedContext("staff-1").firestore();
    await assertFails(
      updateDoc(doc(staffDb, "orders/order-1"), {
        status: "accepted",
        customerName: deleteField(),
      })
    );
  });

  it("does not allow customers to update order status directly", async function () {
    await seedOrder();
    const customerDb = testEnv.authenticatedContext("customer-1").firestore();
    await assertFails(
      updateDoc(doc(customerDb, "orders/order-1"), {
        status: "accepted",
        updatedAt: "2026-12-23T01:00:00Z",
      })
    );
  });

  it("allows customers to cancel eligible pending orders", async function () {
    await seedOrder();
    const customerDb = testEnv.authenticatedContext("customer-1").firestore();
    await assertSucceeds(
      updateDoc(doc(customerDb, "orders/order-1"), {
        status: "cancelled",
        updatedAt: "2026-12-23T01:00:00Z",
      })
    );
  });

  it("allows managers to use staff status permissions", async function () {
    await seedOrder();
    const managerDb = testEnv.authenticatedContext("manager-1").firestore();
    await assertSucceeds(
      updateDoc(doc(managerDb, "orders/order-1"), {
        status: "accepted",
        updatedAt: "2026-12-23T01:00:00Z",
      })
    );
    await assertFails(
      updateDoc(doc(managerDb, "orders/order-1"), {
        status: "accepted",
        totalAmount: 1,
      })
    );
  });

  it("keeps customer profile roles and identities protected", async function () {
    const customerDb = testEnv.authenticatedContext("customer-1").firestore();
    await assertSucceeds(
      updateDoc(doc(customerDb, "users/customer-1"), {
        displayName: "Customer One Updated",
        updatedAt: "2026-12-23T01:00:00Z",
      })
    );
    await assertFails(
      updateDoc(doc(customerDb, "users/customer-1"), {
        role: "manager",
      })
    );
    await assertFails(
      updateDoc(doc(customerDb, "users/customer-1"), {
        email: "changed@example.com",
      })
    );
    await assertFails(
      updateDoc(doc(customerDb, "users/staff-1"), {
        displayName: "Unauthorized Staff Update",
      })
    );
    await assertFails(
      updateDoc(doc(customerDb, "users/customer-1"), {
        email: deleteField(),
      })
    );
    await assertFails(
      updateDoc(doc(customerDb, "users/customer-1"), {
        displayName: deleteField(),
      })
    );
  });
});
