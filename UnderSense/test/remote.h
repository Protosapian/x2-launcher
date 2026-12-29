static void Remote() {
    std::ifstream f("C:\\us_in.txt"); std::string line; if (!f) return; std::vector<std::string> all; while (std::getline(f, line)) all.push_back(line); f.close(); DeleteFileA("C:\\us_in.txt");
    std::ofstream o("C:\\us_out.tmp");
    for (auto& l : all) {
        char k[64] = {}; double a = 0, b = 0, c = 0; sscanf(l.c_str(), "%63s", k); const char* rest = l.c_str() + strlen(k);
        if (!strcmp(k, "cmd")) { sscanf(rest, "%lf %lf %lf", &a, &b, &c); Send((int)a, b, c); }
        else if (!strcmp(k, "act")) { sscanf(rest, "%lf", &a); Do((Act)(int)a); }
        else if (!strcmp(k, "open")) { sscanf(rest, "%lf %lf", &a, &b); Open = a; Tab = (int)b; }
        else if (!strcmp(k, "dump")) { for (int i = O_r_hp; i < O_COUNT; i++) o << KEYS[i] + 2 << "=" << G[i] << " "; o << "items="; for (int i = 200; i < 208; i++) o << G[i] << ","; o << " mon=" << G[210] << "/" << G[211] << " boxes=" << Boxes.size() << " me=" << (Boxes.empty() ? 0 : Boxes[0].x1) << "," << (Boxes.empty() ? 0 : Boxes[0].y1) << " view=" << G[220] << "," << G[221] << "," << G[222] << "," << G[223] << " disp=" << ImGui::GetIO().DisplaySize.x << "x" << ImGui::GetIO().DisplaySize.y << " room=" << RoomName((int)G[O_r_room]) << " note=" << Note << "\n"; }
        else for (int i = 0; i < O_COUNT; i++) if (!strcmp(k, KEYS[i])) G[i] = atof(rest);
    }
    o.close(); MoveFileExA("C:\\us_out.tmp", "C:\\us_out.txt", MOVEFILE_REPLACE_EXISTING);
}
