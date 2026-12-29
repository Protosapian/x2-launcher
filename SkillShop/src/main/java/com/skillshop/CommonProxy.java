package com.skillshop;

import com.skillshop.net.HitMessage;
import com.skillshop.net.ProfilesMessage;
import com.skillshop.net.RealmMessage;
import com.skillshop.net.SyncMessage;

public class CommonProxy {
    public void preInit() {}

    public void onSync(SyncMessage message) {}

    public void onRealm(RealmMessage message) {}

    public void onShow(int tab) {}

    public void onHit(HitMessage message) {}

    public void onProfiles(ProfilesMessage message) {}
}
