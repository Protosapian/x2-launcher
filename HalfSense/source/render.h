#pragma once
#include "models.h"
#include <windows.h>
#include <d3d11.h>
#include <d3dcompiler.h>
#include <condition_variable>
#include <mutex>
#include <set>
#include <thread>

inline ID3D11Device* g_device;
inline ID3D11DeviceContext* g_context;

template <class T> struct Com
{
    T* p = nullptr;
    Com() = default;
    Com(const Com&) = delete;
    Com& operator=(const Com&) = delete;
    ~Com() { reset(); }
    void reset() { if (p) p->Release(); p = nullptr; }
    T** out() { reset(); return &p; }
    T* operator->() const { return p; }
};

struct GpuModel
{
    ModelData info;
    Com<ID3D11Buffer> vertices, indices;
    std::vector<std::unique_ptr<Com<ID3D11ShaderResourceView>>> textures;
    unsigned lastUsed = 0;
};

struct RenderTarget
{
    int size = 0;
    Com<ID3D11Texture2D> color, depth, resolved;
    Com<ID3D11RenderTargetView> rtv;
    Com<ID3D11DepthStencilView> dsv;
    Com<ID3D11ShaderResourceView> srv;
};

struct Thumb
{
    Com<ID3D11Texture2D> texture;
    Com<ID3D11ShaderResourceView> srv;
    unsigned lastUsed = 0;
};

struct ModelView
{
    float yaw = 0.7f, pitch = 0.35f, zoom = 1;
    int skin = 0;
    float tint[3] = { 1, 1, 1 };
};

struct ShaderConstants
{
    float center[3], distance;
    float yawSin, yawCos, pitchSin, pitchCos;
    float focal, nearZ, farZ, alphaTest;
    float tint[3], opacity;
};

inline const char* MODEL_SHADER = R"(
cbuffer Constants : register(b0)
{
    float3 center; float distance_;
    float yawSin, yawCos, pitchSin, pitchCos;
    float focal, nearZ, farZ, alphaTest;
    float3 tint; float opacity;
};
Texture2D tex : register(t0);
SamplerState samp : register(s0);
struct V { float4 pos : SV_Position; float3 normal : NORMAL; float2 uv : TEXCOORD0; };
float3 toView(float3 p)
{
    float3 a = float3(p.x * yawCos - p.y * yawSin, p.x * yawSin + p.y * yawCos, p.z);
    return float3(a.y, a.z * pitchCos - a.x * pitchSin, a.x * pitchCos + a.z * pitchSin);
}
V vs(float3 pos : POSITION, float3 normal : NORMAL, float2 uv : TEXCOORD0)
{
    float3 p = toView(pos - center);
    float w = distance_ - p.z;
    V o;
    o.pos = float4(p.xy * focal, (w - nearZ) * farZ / (farZ - nearZ), w);
    o.normal = toView(normal);
    o.uv = uv;
    return o;
}
float4 ps(V i) : SV_Target
{
    float4 c = tex.Sample(samp, i.uv);
    if (alphaTest > 0) clip(c.a - alphaTest);
    float3 n = normalize(i.normal);
    float key = saturate(dot(n, normalize(float3(-0.45, 0.65, 0.6))) * 0.5 + 0.5);
    float rim = pow(saturate(1 - abs(n.z)), 3) * 0.25;
    float3 lit = c.rgb * tint * (0.6 + 1.35 * key * key) + 0.035 + rim * 0.6;
    return float4(lit, opacity > 0 ? 1 : max(c.a, 0.25));
}
)";

struct Renderer
{
    Com<ID3D11VertexShader> vs;
    Com<ID3D11PixelShader> ps;
    Com<ID3D11InputLayout> layout;
    Com<ID3D11Buffer> constants;
    Com<ID3D11SamplerState> sampler;
    Com<ID3D11RasterizerState> raster;
    Com<ID3D11BlendState> opaque, blend;
    Com<ID3D11DepthStencilState> depth, depthRead;
    Com<ID3D11ShaderResourceView> white;
    bool ready = false;
};
inline Renderer g_renderer;

inline void CreateTextureView(const TextureData& data, ID3D11ShaderResourceView** view)
{
    if (data.format == TextureData::None)
        return;
    static const DXGI_FORMAT formats[] = { DXGI_FORMAT_UNKNOWN, DXGI_FORMAT_R8G8B8A8_UNORM, DXGI_FORMAT_BC1_UNORM, DXGI_FORMAT_BC2_UNORM, DXGI_FORMAT_BC3_UNORM };
    // D3D wants every level after the first to be exactly half, so stop where a file doesn't do that.
    std::vector<D3D11_SUBRESOURCE_DATA> levels;
    for (auto& mip : data.mips)
    {
        int level = (int)levels.size();
        if (mip.width != std::max(1, data.mips[0].width >> level) || mip.height != std::max(1, data.mips[0].height >> level))
            break;
        int blocks = std::max(1, (mip.width + 3) / 4);
        UINT pitch = data.format == TextureData::RGBA ? mip.width * 4 : blocks * (data.format == TextureData::BC1 ? 8 : 16);
        levels.push_back({ mip.data.data(), pitch, 0 });
    }
    D3D11_TEXTURE2D_DESC desc = {};
    desc.Width = data.mips[0].width;
    desc.Height = data.mips[0].height;
    desc.MipLevels = (UINT)levels.size();
    desc.ArraySize = 1;
    desc.Format = formats[data.format];
    desc.SampleDesc.Count = 1;
    desc.Usage = D3D11_USAGE_IMMUTABLE;
    desc.BindFlags = D3D11_BIND_SHADER_RESOURCE;
    Com<ID3D11Texture2D> texture;
    if (SUCCEEDED(g_device->CreateTexture2D(&desc, levels.data(), texture.out())))
        g_device->CreateShaderResourceView(texture.p, nullptr, view);
}

inline bool InitRenderer()
{
    Renderer& r = g_renderer;
    Com<ID3DBlob> vs, ps;
    if (FAILED(D3DCompile(MODEL_SHADER, strlen(MODEL_SHADER), nullptr, nullptr, nullptr, "vs", "vs_4_0", 0, 0, vs.out(), nullptr))
        || FAILED(D3DCompile(MODEL_SHADER, strlen(MODEL_SHADER), nullptr, nullptr, nullptr, "ps", "ps_4_0", 0, 0, ps.out(), nullptr)))
        return false;
    g_device->CreateVertexShader(vs->GetBufferPointer(), vs->GetBufferSize(), nullptr, r.vs.out());
    g_device->CreatePixelShader(ps->GetBufferPointer(), ps->GetBufferSize(), nullptr, r.ps.out());
    D3D11_INPUT_ELEMENT_DESC elements[] = {
        { "POSITION", 0, DXGI_FORMAT_R32G32B32_FLOAT, 0, 0, D3D11_INPUT_PER_VERTEX_DATA, 0 },
        { "NORMAL", 0, DXGI_FORMAT_R32G32B32_FLOAT, 0, 12, D3D11_INPUT_PER_VERTEX_DATA, 0 },
        { "TEXCOORD", 0, DXGI_FORMAT_R32G32_FLOAT, 0, 24, D3D11_INPUT_PER_VERTEX_DATA, 0 },
    };
    g_device->CreateInputLayout(elements, 3, vs->GetBufferPointer(), vs->GetBufferSize(), r.layout.out());

    D3D11_BUFFER_DESC buffer = { sizeof(ShaderConstants), D3D11_USAGE_DEFAULT, D3D11_BIND_CONSTANT_BUFFER, 0, 0, 0 };
    g_device->CreateBuffer(&buffer, nullptr, r.constants.out());

    D3D11_SAMPLER_DESC sampler = {};
    sampler.Filter = D3D11_FILTER_ANISOTROPIC;
    sampler.MaxAnisotropy = 8;
    sampler.AddressU = sampler.AddressV = sampler.AddressW = D3D11_TEXTURE_ADDRESS_WRAP;
    sampler.ComparisonFunc = D3D11_COMPARISON_NEVER;
    sampler.MaxLOD = D3D11_FLOAT32_MAX;
    g_device->CreateSamplerState(&sampler, r.sampler.out());

    D3D11_RASTERIZER_DESC raster = {};
    raster.FillMode = D3D11_FILL_SOLID;
    raster.CullMode = D3D11_CULL_NONE;
    raster.DepthClipEnable = TRUE;
    raster.MultisampleEnable = TRUE;
    g_device->CreateRasterizerState(&raster, r.raster.out());

    D3D11_BLEND_DESC blend = {};
    blend.RenderTarget[0].RenderTargetWriteMask = D3D11_COLOR_WRITE_ENABLE_ALL;
    g_device->CreateBlendState(&blend, r.opaque.out());
    blend.RenderTarget[0] = { TRUE, D3D11_BLEND_SRC_ALPHA, D3D11_BLEND_INV_SRC_ALPHA, D3D11_BLEND_OP_ADD, D3D11_BLEND_ONE,
        D3D11_BLEND_INV_SRC_ALPHA, D3D11_BLEND_OP_ADD, D3D11_COLOR_WRITE_ENABLE_ALL };
    g_device->CreateBlendState(&blend, r.blend.out());

    D3D11_DEPTH_STENCIL_DESC depth = {};
    depth.DepthEnable = TRUE;
    depth.DepthWriteMask = D3D11_DEPTH_WRITE_MASK_ALL;
    depth.DepthFunc = D3D11_COMPARISON_LESS_EQUAL;
    g_device->CreateDepthStencilState(&depth, r.depth.out());
    depth.DepthWriteMask = D3D11_DEPTH_WRITE_MASK_ZERO;
    g_device->CreateDepthStencilState(&depth, r.depthRead.out());

    TextureData white;
    white.format = TextureData::RGBA;
    white.mips.push_back({ 1, 1, { 190, 190, 190, 255 } });
    CreateTextureView(white, r.white.out());
    r.ready = r.vs.p && r.ps.p && r.layout.p && r.constants.p && r.white.p;
    return r.ready;
}

inline void CreateTarget(RenderTarget& t, int size)
{
    if (t.size == size)
        return;
    t.size = size;
    D3D11_TEXTURE2D_DESC desc = { (UINT)size, (UINT)size, 1, 1, DXGI_FORMAT_R8G8B8A8_UNORM, { 4, 0 }, D3D11_USAGE_DEFAULT, D3D11_BIND_RENDER_TARGET, 0, 0 };
    if (FAILED(g_device->CreateTexture2D(&desc, nullptr, t.color.out())))
    {
        desc.SampleDesc.Count = 1;
        g_device->CreateTexture2D(&desc, nullptr, t.color.out());
    }
    g_device->CreateRenderTargetView(t.color.p, nullptr, t.rtv.out());
    desc.Format = DXGI_FORMAT_D24_UNORM_S8_UINT;
    desc.BindFlags = D3D11_BIND_DEPTH_STENCIL;
    g_device->CreateTexture2D(&desc, nullptr, t.depth.out());
    g_device->CreateDepthStencilView(t.depth.p, nullptr, t.dsv.out());
    desc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
    desc.SampleDesc.Count = 1;
    desc.BindFlags = D3D11_BIND_SHADER_RESOURCE;
    g_device->CreateTexture2D(&desc, nullptr, t.resolved.out());
    g_device->CreateShaderResourceView(t.resolved.p, nullptr, t.srv.out());
}

inline std::shared_ptr<GpuModel> Upload(ModelData&& data)
{
    auto model = std::make_shared<GpuModel>();
    model->info = std::move(data);
    ModelData& info = model->info;
    if (!info.ok)
        return model;
    D3D11_BUFFER_DESC desc = { (UINT)(info.vertices.size() * sizeof(Vertex)), D3D11_USAGE_IMMUTABLE, D3D11_BIND_VERTEX_BUFFER, 0, 0, 0 };
    D3D11_SUBRESOURCE_DATA source = { info.vertices.data(), 0, 0 };
    g_device->CreateBuffer(&desc, &source, model->vertices.out());
    desc.ByteWidth = (UINT)(info.indices.size() * 4);
    desc.BindFlags = D3D11_BIND_INDEX_BUFFER;
    source.pSysMem = info.indices.data();
    g_device->CreateBuffer(&desc, &source, model->indices.out());
    for (auto& material : info.materials)
    {
        auto view = std::make_unique<Com<ID3D11ShaderResourceView>>();
        CreateTextureView(material.texture, view->out());
        model->textures.push_back(std::move(view));
        material.texture.mips.clear();
    }
    info.ok = model->vertices.p && model->indices.p;
    std::vector<Vertex>().swap(info.vertices);
    std::vector<uint32_t>().swap(info.indices);
    return model;
}

inline void RenderModel(const GpuModel& model, RenderTarget& target, const ModelView& view)
{
    const ModelData& info = model.info;
    float clear[4] = {};
    g_context->ClearRenderTargetView(target.rtv.p, clear);
    g_context->ClearDepthStencilView(target.dsv.p, D3D11_CLEAR_DEPTH, 1, 0);
    if (info.ok)
    {
        ShaderConstants c = {};
        float radius = 0;
        for (int i = 0; i < 3; i++)
        {
            c.center[i] = (info.mins[i] + info.maxs[i]) / 2;
            radius += (info.maxs[i] - info.mins[i]) * (info.maxs[i] - info.mins[i]) / 4;
            c.tint[i] = view.tint[i];
        }
        radius = std::max(0.5f, std::sqrt(radius));
        const float halfFov = 0.24f;
        c.distance = radius / std::sin(halfFov);
        c.focal = view.zoom * 1.12f / std::tan(halfFov);
        c.nearZ = std::max(0.05f, c.distance - radius * 1.1f);
        c.farZ = c.distance + radius * 1.1f;
        c.yawSin = std::sin(view.yaw);
        c.yawCos = std::cos(view.yaw);
        c.pitchSin = std::sin(view.pitch);
        c.pitchCos = std::cos(view.pitch);

        Renderer& r = g_renderer;
        D3D11_VIEWPORT viewport = { 0, 0, (float)target.size, (float)target.size, 0, 1 };
        UINT stride = sizeof(Vertex), offset = 0;
        g_context->OMSetRenderTargets(1, &target.rtv.p, target.dsv.p);
        g_context->RSSetViewports(1, &viewport);
        g_context->RSSetState(r.raster.p);
        g_context->IASetInputLayout(r.layout.p);
        g_context->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
        g_context->IASetVertexBuffers(0, 1, &model.vertices.p, &stride, &offset);
        g_context->IASetIndexBuffer(model.indices.p, DXGI_FORMAT_R32_UINT, 0);
        g_context->VSSetShader(r.vs.p, nullptr, 0);
        g_context->PSSetShader(r.ps.p, nullptr, 0);
        g_context->GSSetShader(nullptr, nullptr, 0);
        g_context->VSSetConstantBuffers(0, 1, &r.constants.p);
        g_context->PSSetConstantBuffers(0, 1, &r.constants.p);
        g_context->PSSetSamplers(0, 1, &r.sampler.p);
        for (bool translucent : { false, true })
            for (auto& part : info.parts)
            {
                int material = part.texture;
                if (!info.skins.empty())
                {
                    auto& skin = info.skins[std::clamp(view.skin, 0, (int)info.skins.size() - 1)];
                    material = part.texture >= 0 && part.texture < (int)skin.size() ? skin[part.texture] : -1;
                }
                bool known = material >= 0 && material < (int)info.materials.size();
                bool seeThrough = known && info.materials[material].translucent;
                if (seeThrough != translucent)
                    continue;
                c.alphaTest = known && info.materials[material].alphaTest ? 0.5f : 0;
                c.opacity = seeThrough ? 0.0f : 1.0f;
                g_context->UpdateSubresource(r.constants.p, 0, nullptr, &c, 0, 0);
                ID3D11ShaderResourceView* texture = known ? model.textures[material]->p : nullptr;
                if (!texture)
                    texture = r.white.p;
                g_context->PSSetShaderResources(0, 1, &texture);
                g_context->OMSetBlendState(seeThrough ? r.blend.p : r.opaque.p, nullptr, 0xFFFFFFFF);
                g_context->OMSetDepthStencilState(seeThrough ? r.depthRead.p : r.depth.p, 0);
                g_context->DrawIndexed(part.count, part.start, 0);
            }
        g_context->OMSetRenderTargets(0, nullptr, nullptr);
    }
    g_context->ResolveSubresource(target.resolved.p, 0, target.color.p, 0, DXGI_FORMAT_R8G8B8A8_UNORM);
}

struct ModelLoader
{
    std::mutex lock;
    std::condition_variable wake;
    std::vector<std::string> wanted;
    std::set<std::string> busy;
    std::vector<std::pair<std::string, ModelData>> done;
    bool started = false;

    void start()
    {
        if (started)
            return;
        started = true;
        for (int i = 0; i < 2; i++)
            std::thread([this] {
                for (;;)
                {
                    std::string model;
                    {
                        std::unique_lock guard(lock);
                        wake.wait(guard, [this] { return !wanted.empty(); });
                        model = wanted.front();
                        wanted.erase(wanted.begin());
                        busy.insert(model);
                    }
                    ModelData data = LoadModel(model, 512);
                    std::lock_guard guard(lock);
                    done.emplace_back(model, std::move(data));
                }
            }).detach();
    }

    // Replaces the queue each frame, so tiles you scrolled past don't hold up the ones on screen.
    void request(const std::vector<std::string>& models)
    {
        std::lock_guard guard(lock);
        wanted.clear();
        for (auto& model : models)
            if (!busy.count(model))
                wanted.push_back(model);
        if (!wanted.empty())
            wake.notify_all();
    }

    bool take(std::pair<std::string, ModelData>& result)
    {
        std::lock_guard guard(lock);
        if (done.empty())
            return false;
        result = std::move(done.back());
        done.pop_back();
        busy.erase(result.first);
        return true;
    }
};

inline ModelLoader& g_loader = *new ModelLoader;
