#include <cstdint>
#include <cstdlib>
#include <chrono>
#include <cstring>
#include <functional>
#include <iostream>
#include <unistd.h>
#include <thread>
#include <mutex>
#include <memory>
// #include "BeldexWalletListener.h"
#ifdef ANDROID
#include "../External/android/beldex/include/wallet2_api.h"
#else
#include "../External/ios/beldex/include/wallet2_api.h"
#endif

namespace Beldex = Wallet;

// Macro to force symbol visibility, and prevent the symbol being stripped
#define EXPORT __attribute__((visibility("default"))) __attribute__((used))

extern "C"
{
    typedef struct
    {
        bool good;
        char error[1023];
    } status_and_error;
    void set_error(status_and_error& sae, std::string_view error) {
        size_t len = std::min(error.size(), sizeof(sae.error)-1);
        std::memcpy(sae.error, error.data(), len);
        sae.error[len] = '\0';
    }
    status_and_error make_status_and_error(bool good, std::string_view error) {
        status_and_error sae;
        sae.good = good;
        set_error(sae, error);
        return sae;
    }
    status_and_error make_good_status() {
        return make_status_and_error(true, "");
    }
    status_and_error make_fail_status(std::string_view error) {
        return make_status_and_error(false, error);
    }


    struct SubaddressRow
    {
        uint64_t id;
        char *address;
        char *label;

        SubaddressRow(std::size_t _id, char *_address, char *_label)
        {
            id = static_cast<uint64_t>(_id);
            address = _address;
            label = _label;
        }
    };

    struct AccountRow
    {
        uint64_t id;
        char *label;

        AccountRow(std::size_t _id, char *_label)
        {
            id = static_cast<uint64_t>(_id);
            label = _label;
        }
    };

    struct BeldexWalletListener : Beldex::WalletListener
    {
        uint64_t m_height;
        bool m_need_to_refresh;
        bool m_new_transaction;

        BeldexWalletListener()
        {
            m_height = 0;
            m_need_to_refresh = false;
            m_new_transaction = false;
        }

        void moneySpent(const std::string &txId, uint64_t amount)
        {
            m_new_transaction = true;
        }

        void moneyReceived(const std::string &txId, uint64_t amount)
        {
            m_new_transaction = true;
        }

        void unconfirmedMoneyReceived(const std::string &txId, uint64_t amount)
        {
            m_new_transaction = true;
        }

        void newBlock(uint64_t height)
        {
            m_height = height;
        }

        void updated()
        {
            m_new_transaction = true;
        }

        void refreshed()
        {
            m_need_to_refresh = true;
        }

        void resetNeedToRefresh()
        {
            m_need_to_refresh = false;
        }

        bool isNeedToRefresh()
        {
            return m_need_to_refresh;
        }

        bool isNewTransactionExist()
        {
            return m_new_transaction;
        }

        void resetIsNewTransactionExist()
        {
            m_new_transaction = false;
        }

        uint64_t height()
        {
            return m_height;
        }
    };

    struct TransactionInfoRow
    {
        uint64_t amount;
        uint64_t fee;
        uint64_t blockHeight;
        uint64_t confirmations;
        uint32_t subaddrAccount;
        int8_t direction;
        int8_t isPending;

        char *hash;
        char *paymentId;

        int64_t datetime;
        int8_t isBns;

        TransactionInfoRow(Beldex::TransactionInfo *transaction)
        {
            amount = transaction->amount();
            fee = transaction->fee();
            blockHeight = transaction->blockHeight();
            subaddrAccount = transaction->subaddrAccount();
            confirmations = transaction->confirmations();
            datetime = static_cast<int64_t>(transaction->timestamp());
            direction = transaction->direction();
            isPending = static_cast<int8_t>(transaction->isPending());
            std::string *hash_str = new std::string(transaction->hash());
            hash = strdup(hash_str->c_str());
            paymentId = strdup(transaction->paymentId().c_str());
            isBns = static_cast<int8_t>(transaction->isBns());
        }
    };

    struct PendingTransactionRaw
    {
        uint64_t amount;
        uint64_t fee;
        char *hash;
        Beldex::PendingTransaction *transaction;

        PendingTransactionRaw(Beldex::PendingTransaction *_transaction)
            : amount(0), fee(0), hash(nullptr), transaction(_transaction)
        {
            if (_transaction == nullptr)
                return;

            amount = _transaction->amount();
            fee = _transaction->fee();
            const std::vector<std::string> txids = _transaction->txid();
            hash = strdup(txids.empty() ? "" : txids.front().c_str());
        }
    };

    struct StakeRow
    {
       char *service_node_key;
       uint64_t amount;
       uint64_t unlock_height;
       int awaiting;
       int decommissioned;

       explicit StakeRow(const Wallet::stakeInfo& info):
           service_node_key{strdup(info.mn_pubkey.c_str())},
           amount{info.stake},
           unlock_height{info.unlock_height.value_or(0)},
           awaiting{(int)info.awaiting},
           decommissioned{(int)info.decommissioned}
           {}

    };

    struct BnsRow
    {
       char *name;
       char *name_hash;
       char *owner;
       char *backup_owner;
       char *encrypted_bchat_value;
       char *encrypted_wallet_value;
       char *encrypted_belnet_value;
       char *encrypted_eth_addr_value;
       char *value_bchat;
       char *value_wallet;
       char *value_belnet;
       char *value_eth_addr;

       uint64_t update_height;
       uint64_t expiration_height;
       
       // Asigning the BNS data's into the native variables
       explicit BnsRow(const Wallet::bnsInfo& info):
           name{strdup(info.name.c_str())},
           name_hash{strdup(info.name_hash.c_str())},
           owner{strdup(info.owner.c_str())},
           backup_owner{strdup(info.backup_owner.c_str())},
           encrypted_bchat_value{strdup(info.encrypted_bchat_value.c_str())},
           encrypted_wallet_value{strdup(info.encrypted_wallet_value.c_str())},
           encrypted_belnet_value{strdup(info.encrypted_belnet_value.c_str())},
           encrypted_eth_addr_value{strdup(info.encrypted_eth_addr_value.c_str())},
           value_bchat{strdup(info.value_bchat.c_str())},
           value_wallet{strdup(info.value_wallet.c_str())},
           value_belnet{strdup(info.value_belnet.c_str())},
           value_eth_addr{strdup(info.value_eth_addr.c_str())},
           update_height{info.update_height},
           expiration_height{info.expiration_height}
           {}

    };

    struct StakeUnlockResult
    {
      bool success;
      char *msg;
      Beldex::PendingTransaction *pendingTransaction;

      StakeUnlockResult(bool _success, char *_msg,  Beldex::PendingTransaction *_pendingTransaction)
      {
        success = _success;
        msg = _msg;
        pendingTransaction = _pendingTransaction;
      }
    };

    BeldexWalletListener *m_listener = nullptr;
    uint64_t m_last_known_wallet_height = 0;
    uint64_t m_cached_syncing_blockchain_height = 0;
    std::mutex store_mutex;

    // Dart calls these exports from several isolates (threads) at once, e.g.
    // get_current_height from a compute() isolate while the UI isolate closes
    // the wallet. Each call takes its own reference to the current wallet, so
    // a wallet that is closed or swapped stays alive until every call still
    // using it has returned; the last reference then closes it. Swapping and
    // closing never wait for running calls, and when no wallet is open the
    // exports return a safe fallback instead of dereferencing null.
    std::mutex wallet_ptr_mutex; // held only briefly; guards the globals above too
    std::shared_ptr<Beldex::Wallet> m_wallet_ref;
    static const char *const NO_WALLET_ERROR = "Wallet is not open";

    extern "C++" std::shared_ptr<Beldex::Wallet> acquire_wallet()
    {
        std::lock_guard<std::mutex> lock{wallet_ptr_mutex};
        return m_wallet_ref;
    }

#define REQUIRE_WALLET(on_missing) \
    const std::shared_ptr<Beldex::Wallet> _wallet_ref = acquire_wallet(); \
    if (!_wallet_ref) { on_missing; } \
    Beldex::Wallet *const m_wallet = _wallet_ref.get();

    extern "C++" template <typename T>
    T *alloc_empty()
    {
        // Non-null so Dart never builds a list view over address 0.
        return static_cast<T *>(malloc(sizeof(T)));
    }


    extern "C++" std::shared_ptr<Beldex::Wallet> make_wallet_ref(Beldex::Wallet *wallet)
    {
        if (wallet == nullptr)
            return nullptr;

        return std::shared_ptr<Beldex::Wallet>(wallet, [](Beldex::Wallet *w) {
            // Joins the refresh thread and stores the wallet, so it can be
            // slow; it runs on whichever thread drops the last reference.
            Beldex::WalletManagerFactory::getWalletManager()->closeWallet(w);
        });
    }

    // Makes `wallet` current. The previous wallet is closed once no running
    // call is using it any more.
    void change_current_wallet(Beldex::Wallet *wallet)
    {
        std::shared_ptr<Beldex::Wallet> next = make_wallet_ref(wallet);
        std::shared_ptr<Beldex::Wallet> previous;
        {
            std::lock_guard<std::mutex> lock{wallet_ptr_mutex};
            previous = std::move(m_wallet_ref);
            m_wallet_ref = std::move(next);
            // The old listener stays registered with the old wallet, whose
            // refresh thread may still call it, so it is not freed here.
            m_listener = nullptr;
            m_last_known_wallet_height = 0;
            m_cached_syncing_blockchain_height = 0;
        }
        // `previous` is released here, outside the mutex; if nothing else
        // holds it, the old wallet is closed now.
    }

    EXPORT
    Beldex::Wallet *get_current_wallet()
    {
        return acquire_wallet().get();
    }

    EXPORT
    status_and_error create_wallet(char *path, char *password, char *language, int32_t networkType)
    {
        Beldex::NetworkType _networkType = static_cast<Beldex::NetworkType>(networkType);
        Beldex::WalletManagerBase *walletManager = Beldex::WalletManagerFactory::getWalletManager();
        Beldex::Wallet *wallet = walletManager->createWallet(path, password, language, _networkType);

        auto stat = wallet->status();

        if (stat.first != Beldex::Wallet::Status_Ok)
            return make_fail_status(stat.second);

        walletManager->closeWallet(wallet);
        wallet = walletManager->openWallet(path, password, _networkType);

        stat = wallet->status();

        if (stat.first != Beldex::Wallet::Status_Ok)
            return make_fail_status(stat.second);

        change_current_wallet(wallet);

        return make_good_status();
    }

    EXPORT
    status_and_error restore_wallet_from_seed(char *path, char *password, char *seed, int32_t networkType, uint64_t restoreHeight)
    {
        Beldex::NetworkType _networkType = static_cast<Beldex::NetworkType>(networkType);
        Beldex::Wallet *wallet = Beldex::WalletManagerFactory::getWalletManager()->recoveryWallet(
                path, password, seed, _networkType, restoreHeight);

        auto [status, errorString] = wallet->status();

        if (status != Beldex::Wallet::Status_Ok)
        {
            return make_fail_status(errorString);
        }

        change_current_wallet(wallet);
        return make_good_status();
    }

    EXPORT
    status_and_error restore_wallet_from_keys(char *path, char *password, char *language, char *address, char *viewKey, char *spendKey, int32_t networkType, uint64_t restoreHeight)
    {
        Beldex::NetworkType _networkType = static_cast<Beldex::NetworkType>(networkType);
        Beldex::Wallet *wallet = Beldex::WalletManagerFactory::getWalletManager()->createWalletFromKeys(
            std::string(path),
            std::string(password),
            std::string(language),
            _networkType,
            (uint64_t)restoreHeight,
            std::string(address),
            std::string(viewKey),
            std::string(spendKey));


        auto [status, errorString] = wallet->status();

        if (status != Beldex::Wallet::Status_Ok || !errorString.empty())
        {
            return make_fail_status(errorString);
        }

        change_current_wallet(wallet);
        return make_good_status();
    }

    EXPORT
    void load_wallet(char *path, char *password, int32_t nettype)
    {
        nice(19);
        Beldex::NetworkType networkType = static_cast<Beldex::NetworkType>(nettype);
        Beldex::Wallet *wallet = Beldex::WalletManagerFactory::getWalletManager()->openWallet(std::string(path), std::string(password), networkType);
        change_current_wallet(wallet);
    }

    EXPORT
    bool is_wallet_exist(char *path)
    {
        return Beldex::WalletManagerFactory::getWalletManager()->walletExists(std::string(path));
    }

    EXPORT
    void close_current_wallet()
    {
        change_current_wallet(nullptr);
    }

    EXPORT
    char *get_filename()
    {
        REQUIRE_WALLET(return strdup(""));
        return strdup(m_wallet->filename().c_str());
    }

    EXPORT
    char *secret_view_key()
    {
        REQUIRE_WALLET(return strdup(""));
        return strdup(m_wallet->secretViewKey().c_str());
    }

    EXPORT
    char *public_view_key()
    {
        REQUIRE_WALLET(return strdup(""));
        return strdup(m_wallet->publicViewKey().c_str());
    }

    EXPORT
    char *secret_spend_key()
    {
        REQUIRE_WALLET(return strdup(""));
        return strdup(m_wallet->secretSpendKey().c_str());
    }

    EXPORT
    char *public_spend_key()
    {
        REQUIRE_WALLET(return strdup(""));
        return strdup(m_wallet->publicSpendKey().c_str());
    }

    EXPORT
    char *get_address(uint32_t account_index, uint32_t address_index)
    {
        REQUIRE_WALLET(return strdup(""));
        return strdup(m_wallet->address(account_index, address_index).c_str());
    }

    EXPORT
    const char *seed()
    {
        REQUIRE_WALLET(return strdup(""));
        return strdup(m_wallet->seed().c_str());
    }

    EXPORT
    uint64_t get_full_balance(uint32_t account_index)
    {
        REQUIRE_WALLET(return 0);
        return m_wallet->balance(account_index);
    }

    EXPORT
    uint64_t get_unlocked_balance(uint32_t account_index)
    {
        REQUIRE_WALLET(return 0);
        return m_wallet->unlockedBalance(account_index);
    }

    EXPORT
    uint64_t get_current_height()
    {
        REQUIRE_WALLET(return 0);
        return m_wallet->blockChainHeight();
    }

    EXPORT
    uint64_t get_node_height()
    {
        REQUIRE_WALLET(return 0);
        return m_wallet->daemonBlockChainHeight();
    }

    EXPORT
    bool is_refreshing()
    {
        REQUIRE_WALLET(return 0);
        return m_wallet->isRefreshing();
    }

    EXPORT
    status_and_error connect_to_node()
    {
        REQUIRE_WALLET(return make_fail_status(NO_WALLET_ERROR));
        nice(19);
        bool is_connected = m_wallet->connectToDaemon();

        if (!is_connected)
        {
            return make_fail_status(m_wallet->status().second);
        }

        return make_good_status();
    }

    EXPORT
    status_and_error setup_node(char *address, char *login, char *password, bool use_ssl)
    {
        REQUIRE_WALLET(return make_fail_status(NO_WALLET_ERROR));
        nice(19);
        Beldex::Wallet *wallet = m_wallet;

        std::string _login = "";
        std::string _password = "";

        if (login != nullptr)
            _login = login;

        if (password != nullptr)
            _password = password;

        bool inited = wallet->init(address, 0, _login, _password, use_ssl);

        if (!inited || !wallet->connectToDaemon())
            return make_fail_status(wallet->status().second);

        return make_good_status();
    }

    EXPORT
    bool is_connected()
    {
        REQUIRE_WALLET(return 0);
        return m_wallet->connected();
    }

    EXPORT
    void start_refresh()
    {
        REQUIRE_WALLET(return);
        m_wallet->refreshAsync();
        m_wallet->startRefresh();
    }

    EXPORT
    void set_refresh_from_block_height(uint64_t height)
    {
        REQUIRE_WALLET(return);
        m_wallet->setRefreshFromBlockHeight(height);
    }

    EXPORT
    void set_recovering_from_seed(bool is_recovery)
    {
        REQUIRE_WALLET(return);
        m_wallet->setRecoveringFromSeed(is_recovery);
    }

    EXPORT
    void store(const char *path = "")
    {
        REQUIRE_WALLET(return);
        std::lock_guard<std::mutex> store_lock{store_mutex};
        m_wallet->store(std::string(path));
    }

    EXPORT
    int32_t stake_count() {
        REQUIRE_WALLET(return 0);
       std::unique_ptr<std::vector<Wallet::stakeInfo>> stakes{m_wallet->listCurrentStakes()};
        int32_t count = static_cast<int32_t>(stakes->size());
        return count;
    }

    EXPORT
    intptr_t* stake_get_all() {
        REQUIRE_WALLET(return alloc_empty<intptr_t>());
        std::unique_ptr<std::vector<Wallet::stakeInfo>> stakes{m_wallet->listCurrentStakes()};
        size_t size = stakes->size();
        intptr_t* stakes_out = reinterpret_cast<intptr_t *>(malloc(size * sizeof(intptr_t)));

        for (int i = 0; i < size; i++)
            stakes_out[i] = reinterpret_cast<intptr_t>(new StakeRow((*stakes)[i]));

        return stakes_out;
    }

    // For get the total number of BNS 
    EXPORT
    int32_t bns_count() {
        REQUIRE_WALLET(return 0);
       std::unique_ptr<std::vector<Wallet::bnsInfo>> bnsInfos{m_wallet->MyBns()};
        int32_t count = static_cast<int32_t>(bnsInfos->size());
        return count;
    }

    // For get the BNS details from the library(.a)
    EXPORT
    intptr_t* bns_get_all() {
        REQUIRE_WALLET(return alloc_empty<intptr_t>());
        std::unique_ptr<std::vector<Wallet::bnsInfo>> bnsInfos{m_wallet->MyBns()};
        size_t size = bnsInfos->size();
        intptr_t* bnsInfos_out = reinterpret_cast<intptr_t *>(malloc(size * sizeof(intptr_t)));

        for (int i = 0; i < size; i++)
            bnsInfos_out[i] = reinterpret_cast<intptr_t>(new BnsRow((*bnsInfos)[i]));

        return bnsInfos_out;
    }

    EXPORT
    status_and_error stake_create(char *service_node_key, char *amount, PendingTransactionRaw &pendingTransaction)
    {
        REQUIRE_WALLET(return make_fail_status(NO_WALLET_ERROR));
        nice(19);

        Beldex::PendingTransaction *transaction;

        uint64_t _amount = amount != nullptr
                           ? Beldex::Wallet::amountFromString(amount)
                           : m_wallet->unlockedBalance(0);
        transaction = m_wallet->stakePending(service_node_key, _amount);

        int status = transaction->status().first;

        if (status == Beldex::PendingTransaction::Status::Status_Error || status == Beldex::PendingTransaction::Status::Status_Critical)
        {
            return make_fail_status(transaction->status().second);
        }

        pendingTransaction = PendingTransactionRaw(transaction);
        return make_good_status();
    }

    EXPORT
    bool can_request_stake_unlock(char *service_node_key)
    {
        REQUIRE_WALLET(return 0);
        std::unique_ptr<Beldex::StakeUnlockResult> stakeUnlockResult{m_wallet->canRequestStakeUnlock(service_node_key)};
        return stakeUnlockResult->success();
    }

    EXPORT
    status_and_error submit_stake_unlock(char *service_node_key, PendingTransactionRaw &pendingTransaction)
    {
        REQUIRE_WALLET(return make_fail_status(NO_WALLET_ERROR));
        std::unique_ptr<Beldex::StakeUnlockResult> stakeUnlockResult{m_wallet->requestStakeUnlock(service_node_key)};

        if (stakeUnlockResult->success())
        {
            return make_good_status();
        }
        return make_fail_status(stakeUnlockResult->msg());
    }

    EXPORT
    uint64_t transaction_estimate_fee(uint32_t priority, uint32_t recipients)
    {
        REQUIRE_WALLET(return 0);
        return m_wallet->estimateTransactionFee(priority, recipients);
    }

    EXPORT
    status_and_error transaction_create(char *address, char *amount, uint8_t priority, uint32_t subaddr_account, PendingTransactionRaw &pendingTransaction)
    {
        REQUIRE_WALLET(return make_fail_status(NO_WALLET_ERROR));
        nice(19);

        Beldex::PendingTransaction *transaction;

        std::optional<uint64_t> amt;
        if (amount != nullptr)
            amt = Beldex::Wallet::amountFromString(amount);

        transaction = m_wallet->createTransaction(address, amt, priority, subaddr_account);
        if (transaction == nullptr)
            return make_fail_status("Failed to create transaction.");

        const auto transactionStatus = transaction->status();

        if (transactionStatus.first == Beldex::PendingTransaction::Status::Status_Error ||
            transactionStatus.first == Beldex::PendingTransaction::Status::Status_Critical)
        {
            m_wallet->disposeTransaction(transaction);
            return make_fail_status(transactionStatus.second);
        }

        pendingTransaction = PendingTransactionRaw(transaction);
        return make_good_status();
    }

    EXPORT
    status_and_error bns_buy(char *owner, char *backup_owner, char *mapping_years, char *value_bchat, char *value_wallet, char *value_belnet, char *value_eth_addr, char *name, uint8_t priority, uint32_t subaddr_account,
        PendingTransactionRaw &pendingTransaction)
    {
        REQUIRE_WALLET(return make_fail_status(NO_WALLET_ERROR));
        nice(19);

        Beldex::PendingTransaction *transaction;
        std::string owner_str(owner);
        std::string backup_owner_str(backup_owner);
        std::string mapping_years_str(mapping_years);
        std::string value_bchat_str(value_bchat);
        std::string value_wallet_str(value_wallet);
        std::string value_belnet_str(value_belnet);
        std::string value_eth_addr_str(value_eth_addr);
        std::string name_str(name);
        transaction = m_wallet->createBnsTransaction(owner_str, backup_owner_str, mapping_years_str, value_bchat_str, value_wallet_str, value_belnet_str, value_eth_addr_str, name_str, priority, subaddr_account);

        int status = transaction->status().first;

        if (status == Beldex::PendingTransaction::Status::Status_Error || status == Beldex::PendingTransaction::Status::Status_Critical)
        {
            return make_fail_status(transaction->status().second);
        }

        pendingTransaction = PendingTransactionRaw(transaction);
        return make_good_status();
    }

    EXPORT
    status_and_error create_sweep_all_transaction(uint8_t priority, uint32_t subaddr_account,
        PendingTransactionRaw &pendingTransaction)
    {
        REQUIRE_WALLET(return make_fail_status(NO_WALLET_ERROR));
        nice(19);

        Beldex::PendingTransaction *transaction;
        transaction = m_wallet->createSweepAllTransaction(priority, subaddr_account);

        int status = transaction->status().first;

        if (status == Beldex::PendingTransaction::Status::Status_Error || status == Beldex::PendingTransaction::Status::Status_Critical)
        {
            return make_fail_status(transaction->status().second);
        }

        pendingTransaction = PendingTransactionRaw(transaction);
        return make_good_status();
    }

    EXPORT
    status_and_error bns_update(char *owner, char *backup_owner, char *value_bchat, char *value_wallet, char *value_belnet, char *value_eth_addr, char *name, uint8_t priority, uint32_t subaddr_account,
        PendingTransactionRaw &pendingTransaction)
    {
        REQUIRE_WALLET(return make_fail_status(NO_WALLET_ERROR));
        nice(19);

        Beldex::PendingTransaction *transaction;
        std::string owner_str(owner);
        std::string backup_owner_str(backup_owner);
        std::string value_bchat_str(value_bchat);
        std::string value_wallet_str(value_wallet);
        std::string value_belnet_str(value_belnet);
        std::string value_eth_addr_str(value_eth_addr);
        std::string name_str(name);
        transaction = m_wallet->bnsUpdateTransaction(owner_str, backup_owner_str, value_bchat_str, value_wallet_str, value_belnet_str, value_eth_addr_str, name_str, priority, subaddr_account);

        int status = transaction->status().first;

        if (status == Beldex::PendingTransaction::Status::Status_Error || status == Beldex::PendingTransaction::Status::Status_Critical)
        {
            return make_fail_status(transaction->status().second);
        }

        pendingTransaction = PendingTransactionRaw(transaction);
        return make_good_status();
    }

    EXPORT
    status_and_error bns_renew(char *name, char *mapping_years, uint8_t priority, uint32_t subaddr_account, PendingTransactionRaw &pendingTransaction )
    {
        REQUIRE_WALLET(return make_fail_status(NO_WALLET_ERROR));
        nice(19);

        Beldex::PendingTransaction *transaction;
        std::string name_str(name);
        std::string mapping_years_str(mapping_years);

        transaction = m_wallet->bnsRenewTransaction(name_str, mapping_years_str, priority, subaddr_account);

        int status = transaction->status().first;

        if (status == Beldex::PendingTransaction::Status::Status_Error || status == Beldex::PendingTransaction::Status::Status_Critical)
        {
            return make_fail_status(transaction->status().second);
        }

        pendingTransaction = PendingTransactionRaw(transaction);
        return make_good_status();
    }

    EXPORT
    bool bns_set_record(char *name)
    {
        REQUIRE_WALLET(return 0);
        return m_wallet->setBnsRecord(std::string(name));
    }

    EXPORT
    char *get_names_to_namehash(char *name)
    {
        REQUIRE_WALLET(return strdup(""));
        return strdup(m_wallet->nameToNamehash(std::string(name)).c_str());
    }

    EXPORT
    status_and_error transaction_commit(PendingTransactionRaw *transaction)
    {
        status_and_error result = make_status_and_error(transaction->transaction->commit(), "");

        if (!result.good)
            set_error(result, transaction->transaction->status().second);
        else if (m_listener)
            m_listener->m_new_transaction = true;

        return result;
    }

    EXPORT
    uint64_t get_node_height_or_update(uint64_t base_height)
    {
        if (m_cached_syncing_blockchain_height < base_height) {
            m_cached_syncing_blockchain_height = base_height;
        }

        return m_cached_syncing_blockchain_height;
    }

    EXPORT
    uint64_t get_syncing_height()
    {
        std::lock_guard<std::mutex> lock{wallet_ptr_mutex};
        if (m_listener == nullptr) {
            return 0;
        }

        uint64_t height = m_listener->height();

        if (height <= 1) {
            return 0;
        }

        if (height != m_last_known_wallet_height)
        {
            m_last_known_wallet_height = height;
        }

        return height;
    }

    EXPORT
    uint64_t is_needed_to_refresh()
    {
        std::lock_guard<std::mutex> lock{wallet_ptr_mutex};
        if (m_listener == nullptr) {
            return false;
        }

        bool should_refresh = m_listener->isNeedToRefresh();

        if (should_refresh) {
            m_listener->resetNeedToRefresh();
        }

        return should_refresh;
    }

    EXPORT
    uint8_t is_new_transaction_exist()
    {
        std::lock_guard<std::mutex> lock{wallet_ptr_mutex};
        if (m_listener == nullptr) {
            return false;
        }

        bool is_new_transaction_exist = m_listener->isNewTransactionExist();

        if (is_new_transaction_exist)
        {
            m_listener->resetIsNewTransactionExist();
        }

        return is_new_transaction_exist;
    }

    EXPORT
    void set_listener()
    {
        REQUIRE_WALLET(return);

        std::lock_guard<std::mutex> lock{wallet_ptr_mutex};
        if (m_wallet_ref.get() != m_wallet)
            return; // wallet was swapped while this call started

        m_last_known_wallet_height = 0;

        if (m_listener != nullptr)
        {
            // Already registered with this wallet; just clear its state.
            // (free() on a new'd object was undefined behaviour.)
            m_listener->m_height = 0;
            m_listener->m_need_to_refresh = false;
            m_listener->m_new_transaction = false;
            return;
        }

        m_listener = new BeldexWalletListener();
        m_wallet->setListener(m_listener);
    }

    EXPORT
    int64_t *subaddress_get_all()
    {
        REQUIRE_WALLET(return alloc_empty<int64_t>());
        std::vector<Beldex::SubaddressRow *> _subaddresses = m_wallet->subaddress()->getAll();
        size_t size = _subaddresses.size();
        int64_t *subaddresses = (int64_t *)malloc(size * sizeof(int64_t));

        for (int i = 0; i < size; i++)
        {
            Beldex::SubaddressRow *row = _subaddresses[i];
            SubaddressRow *_row = new SubaddressRow(row->getRowId(), strdup(row->getAddress().c_str()), strdup(row->getLabel().c_str()));
            subaddresses[i] = reinterpret_cast<int64_t>(_row);
        }

        return subaddresses;
    }

    EXPORT
    int64_t *subaddress_get_all_with_size(int32_t *size)
    {
        REQUIRE_WALLET(*size = 0; return alloc_empty<int64_t>());
        std::vector<Beldex::SubaddressRow *> _subaddresses = m_wallet->subaddress()->getAll();
        *size = static_cast<int32_t>(_subaddresses.size());
        int64_t *subaddresses = (int64_t *)malloc(*size * sizeof(int64_t));

        for (int32_t i = 0; i < *size; i++)
        {
            Beldex::SubaddressRow *row = _subaddresses[i];
            SubaddressRow *_row = new SubaddressRow(row->getRowId(), strdup(row->getAddress().c_str()), strdup(row->getLabel().c_str()));
            subaddresses[i] = reinterpret_cast<int64_t>(_row);
        }

        return subaddresses;
    }

    EXPORT
    void subaddress_free_all(int64_t *subaddresses, int32_t size)
    {
        if (subaddresses == nullptr)
        {
            return;
        }

        for (int32_t i = 0; i < size; i++)
        {
            SubaddressRow *row = reinterpret_cast<SubaddressRow *>(subaddresses[i]);
            free(row->address);
            free(row->label);
            delete row;
        }
        free(subaddresses);
    }

    EXPORT
    int32_t subaddress_size()
    {
        REQUIRE_WALLET(return 0);
        std::vector<Beldex::SubaddressRow *> _subaddresses = m_wallet->subaddress()->getAll();
        return static_cast<int32_t>(_subaddresses.size());
    }

    EXPORT
    void subaddress_add_row(uint32_t accountIndex, char *label)
    {
        REQUIRE_WALLET(return);
        m_wallet->subaddress()->addRow(accountIndex, std::string(label));
    }

    EXPORT
    void subaddress_set_label(uint32_t accountIndex, uint32_t addressIndex, char *label)
    {
        REQUIRE_WALLET(return);
        m_wallet->subaddress()->setLabel(accountIndex, addressIndex, std::string(label));
    }

    EXPORT
    void subaddress_refresh(uint32_t accountIndex)
    {
        REQUIRE_WALLET(return);
        m_wallet->subaddress()->refresh(accountIndex);
    }

    EXPORT
    int32_t account_size()
    {
        REQUIRE_WALLET(return 0);
        return static_cast<int32_t>(m_wallet->subaddressAccount()->getAll().size());
    }

    EXPORT
    int64_t *account_get_all()
    {
        REQUIRE_WALLET(return alloc_empty<int64_t>());
        std::vector<Beldex::SubaddressAccountRow *> _accounts = m_wallet->subaddressAccount()->getAll();
        size_t size = _accounts.size();
        int64_t *accounts = (int64_t *)malloc(size * sizeof(int64_t));

        for (int i = 0; i < size; i++)
        {
            Beldex::SubaddressAccountRow *row = _accounts[i];
            AccountRow *_row = new AccountRow(row->getRowId(), strdup(row->getLabel().c_str()));
            accounts[i] = reinterpret_cast<int64_t>(_row);
        }

        return accounts;
    }

    EXPORT
    int64_t *account_get_all_with_size(int32_t *size)
    {
        REQUIRE_WALLET(*size = 0; return alloc_empty<int64_t>());
        std::vector<Beldex::SubaddressAccountRow *> _accounts = m_wallet->subaddressAccount()->getAll();
        *size = static_cast<int32_t>(_accounts.size());
        int64_t *accounts = (int64_t *)malloc(*size * sizeof(int64_t));

        for (int32_t i = 0; i < *size; i++)
        {
            Beldex::SubaddressAccountRow *row = _accounts[i];
            AccountRow *_row = new AccountRow(row->getRowId(), strdup(row->getLabel().c_str()));
            accounts[i] = reinterpret_cast<int64_t>(_row);
        }

        return accounts;
    }

    EXPORT
    void account_free_all(int64_t *accounts, int32_t size)
    {
        if (accounts == nullptr)
        {
            return;
        }

        for (int32_t i = 0; i < size; i++)
        {
            AccountRow *row = reinterpret_cast<AccountRow *>(accounts[i]);
            free(row->label);
            delete row;
        }
        free(accounts);
    }

    EXPORT
    void account_add_row(char *label)
    {
        REQUIRE_WALLET(return);
        m_wallet->subaddressAccount()->addRow(std::string(label));
    }

    EXPORT
    void account_set_label_row(uint32_t account_index, char *label)
    {
        REQUIRE_WALLET(return);
        m_wallet->subaddressAccount()->setLabel(account_index, label);
    }

    EXPORT
    void account_refresh()
    {
        REQUIRE_WALLET(return);
        m_wallet->subaddressAccount()->refresh();
    }

    EXPORT
    int64_t *transactions_get_all()
    {
        REQUIRE_WALLET(return alloc_empty<int64_t>());
        std::vector<Beldex::TransactionInfo *> transactions = m_wallet->history()->getAll();
        size_t size = transactions.size();
        int64_t *transactionAddresses = (int64_t *)malloc(size * sizeof(int64_t));

        for (int i = 0; i < size; i++)
        {
            Beldex::TransactionInfo *row = transactions[i];
            TransactionInfoRow *tx = new TransactionInfoRow(row);
            transactionAddresses[i] = reinterpret_cast<int64_t>(tx);
        }

        return transactionAddresses;
    }

    EXPORT
    void transactions_refresh()
    {
        REQUIRE_WALLET(return);
        m_wallet->history()->refresh();
    }

    EXPORT
    int64_t transactions_count()
    {
        REQUIRE_WALLET(return 0);
        return m_wallet->history()->count();
    }

    EXPORT
    void on_startup(void)
    {
        Beldex::Utils::onStartup();
        Beldex::WalletManagerFactory::setLogLevel(0);
    }

    EXPORT
    void rescan_blockchain()
    {
        REQUIRE_WALLET(return);
        m_wallet->rescanBlockchainAsync();
    }

    EXPORT
    char * get_tx_key(char * txId)
    {
        REQUIRE_WALLET(return strdup(""));
        return strdup(m_wallet->getTxKey(std::string(txId)).c_str());
    }

}