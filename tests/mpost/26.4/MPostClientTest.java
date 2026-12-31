import java.nio.file.*;
import java.util.concurrent.*;
import net.minecraft.client.Minecraft;
import net.minecraft.client.Screenshot;
import net.minecraft.client.main.Main;
import net.minecraft.nbt.*;

public class MPostClientTest {
    static final Path ROOT=Path.of(System.getProperty("mpost.test.dir"));
    static void command(Minecraft mc,String text) throws Exception {
        mc.submit(()->{mc.player.connection.sendCommand(text);}).get(10,TimeUnit.SECONDS);
    }
    static void capture(Minecraft mc,String name) throws Exception {
        var done=new CompletableFuture<Void>();
        mc.execute(()->Screenshot.takeScreenshot(mc.gameRenderer.mainRenderTarget(),image->{
            try(image){image.writeToFile(ROOT.resolve(name+".png"));done.complete(null);}
            catch(Exception e){done.completeExceptionally(e);}
        }));
        done.get(20,TimeUnit.SECONDS);
    }
    static boolean cornerReady(java.awt.image.BufferedImage image) {
        if((image.getRGB(2,2)&0xffffff)!=0xfb13ad) return false;
        for(int row=0;row<2;row++) {
            var color=new java.awt.Color(image.getRGB(image.getWidth()/10,(int)(image.getHeight()*(0.5+row*0.11))));
            if(color.getRed()>=60 || color.getGreen()<=150 || color.getBlue()<=140 || !serialReady(image,row,1)) return false;
        }
        return true;
    }
    static boolean serialReady(java.awt.image.BufferedImage image, int row, int serial) {
        int actual=0;
        for(int bit=0;bit<16;bit++) {
            int x=(int)(image.getWidth()*(0.06+0.14*(bit+0.5)/18));
            var pixel=new java.awt.Color(image.getRGB(x,(int)(image.getHeight()*(0.55+row*0.11))));
            if(pixel.getRed()>150 && pixel.getGreen()>150 && pixel.getBlue()>150) actual|=1<<bit;
            else if(pixel.getRed()>=55 || pixel.getGreen()>=55 || pixel.getBlue()>=55) return false;
        }
        return actual==serial;
    }
    static void awaitFrame(Minecraft mc,String name,java.util.function.Predicate<java.awt.image.BufferedImage> ready) throws Exception {
        long deadline=System.nanoTime()+TimeUnit.SECONDS.toNanos(15);
        int retries=0;
        do {
            capture(mc,name);
            var frame=javax.imageio.ImageIO.read(ROOT.resolve(name+".png").toFile());
            if(ready.test(frame)) {
                System.out.println(name+" frame retries="+retries);
                return;
            }
            retries++;
            Thread.sleep(200);
        } while(System.nanoTime()<deadline);
        throw new AssertionError("Frame transition timeout: "+name);
    }
    static void awaitLanes(Minecraft mc, String name, int... serials) throws Exception {
        for (int attempt=0; attempt<48; attempt++) {
            Thread.sleep(1000);
            capture(mc,name);
            var img=javax.imageio.ImageIO.read(ROOT.resolve(name+".png").toFile());
            boolean ready=true;
            for (int i=0; i<serials.length; i++) {
                int y=5+i*10, rgb=img.getRGB(139,y);
                int serial=0;
                for (int bit=0; bit<16; bit++) {
                    if ((img.getRGB(146+4*bit,y)&255)>200) serial|=1<<bit;
                }
                if (serials[i]==0) {
                    ready &= ((rgb>>16)&255)==64 && serial==0;
                } else {
                    ready &= ((rgb>>16)&255)<60 && ((rgb>>8)&255)>150 && (rgb&255)>140
                             && serial==serials[i];
                }
            }
            if (ready) return;
        }
        throw new AssertionError("M-POST lanes did not settle: "+name);
    }

    static void multichannel(Minecraft mc) throws Exception {
        command(mc,"function mpost:start_multichannel_short");
        awaitLanes(mc,"multi-base",1,1,0,0,1,1,0,0);
        command(mc,"function mpost:corner/expand_short");
        awaitLanes(mc,"multi-short",1,1,1,1,1,1,1,1);

        command(mc,"function mpost:corner/pause_18b");
        Thread.sleep(700);
        command(mc,"function mpost:corner/state_next_18b");
        command(mc,"function mpost:corner/state_next");
        awaitLanes(mc,"multi-control",2,1,1,1,1,1,1,1);
        command(mc,"function mpost:corner/resume_18b");
        awaitLanes(mc,"multi-resume",2,1,1,1,1,2,1,1);

        mc.submit(()->mc.pauseGame(false)).get(10,TimeUnit.SECONDS);
        for(int i=0;i<10 && !mc.isPaused();i++) Thread.sleep(100);
        if (!mc.isPaused()) throw new AssertionError("ESC menu did not pause single-player");
        Thread.sleep(1400);
        capture(mc,"multi-esc");
        Thread.sleep(800);
        capture(mc,"multi-esc-hold");
        mc.submit(()->mc.setScreenAndShow(null)).get(10,TimeUnit.SECONDS);
        for(int i=0;i<10 && mc.isPaused();i++) Thread.sleep(100);
        if (mc.isPaused()) throw new AssertionError("ESC menu did not resume single-player");
        command(mc,"function mpost:corner/state_latest");
        awaitLanes(mc,"multi-latest",3,1,1,1,1,2,1,1);

        command(mc,"function mpost:start_multichannel_dense");
        command(mc,"function mpost:corner/expand_dense");
        // Remove additional senders while their accepted packets still occupy GPU storage.
        Thread.sleep(1400);
        capture(mc,"multi-dense-inflight");
        command(mc,"function mpost:corner/shrink");
        awaitLanes(mc,"multi-dense",1,1,1,1,1,1,1,1);
    }

    static void run() {
        Minecraft mc=null;
        try {
            long until=System.nanoTime()+TimeUnit.SECONDS.toNanos(100);
            while (System.nanoTime()<until) {
                mc=Minecraft.getInstance();
                if (mc!=null && mc.player!=null && mc.player.connection!=null) break;
                Thread.sleep(250);
            }
            if(mc==null || mc.player==null) throw new IllegalStateException("no test player");
            Thread.sleep(2400);
            final var hud=mc.gui.hud;
            mc.submit(()->{if(!hud.isHidden()) hud.toggle();}).get();
            command(mc,"tag @s add mpost_qa_fixed");
            command(mc,"setblock 0 218 0 stone");
            command(mc,"tp @s 0.5 219 0.5 0 0");
            command(mc,"function mpost:start_corner");
            awaitFrame(mc,"corner",MPostClientTest::cornerReady);
            command(mc,"function mpost:corner/show_registers");
            command(mc,"execute as @e[tag=mpost_fixture] at @s run tp @s ~0.75 ~ ~1");
            mc.submit(()->Minecraft.getInstance().getWindow().setWindowed(720,420)).get();
            Thread.sleep(1800); capture(mc,"corner-registers");
            mc.submit(()->Minecraft.getInstance().getWindow().setWindowed(960,540)).get();
            command(mc,"function mpost:heartbeat/start");
            Thread.sleep(2500); awaitFrame(mc,"heartbeat-live",img->((img.getRGB(126,7)>>8)&255)>((img.getRGB(126,7)>>16)&255));
            command(mc,"tag @s remove mpost_heartbeat_active");
            Thread.sleep(4000); awaitFrame(mc,"heartbeat-stopped",img->(img.getRGB(126,7)&0xffffff)==0xff401a);
            command(mc,"tag @s add mpost_heartbeat_active");
            Thread.sleep(1800); awaitFrame(mc,"heartbeat-resumed",img->((img.getRGB(126,7)>>8)&255)>((img.getRGB(126,7)>>16)&255));
            command(mc,"function mpost:start_corner_dense");
            for(int i=0;i<24;i++) {
                Thread.sleep(2000); capture(mc,"corner-dense");
                var img=javax.imageio.ImageIO.read(ROOT.resolve("corner-dense.png").toFile());
                int a=img.getRGB(img.getWidth()/10,img.getHeight()/2);
                int b=img.getRGB(img.getWidth()/10,(int)(img.getHeight()*.61));
                if (((a>>16)&255)<60 && ((a>>8)&255)>150 && ((b>>16)&255)<60 && ((b>>8)&255)>150) break;
            }
            command(mc,"function mpost:start");
            Thread.sleep(3000);capture(mc,"gpu");
            command(mc,"function mpost:start_display");
            Thread.sleep(3000);capture(mc,"display");
            command(mc,"data get entity @e[type=minecraft:text_display,tag=mpost_control,limit=1] text");
            command(mc,"function mpost:display/pause_b");
            Thread.sleep(500);
            command(mc,"function mpost:display/next_b");
            command(mc,"function mpost:display/next");
            Thread.sleep(1500); awaitFrame(mc,"pause-b",img->serialReady(img,0,2));
            command(mc,"function mpost:display/resume_b");
            Thread.sleep(2000);awaitFrame(mc,"next",img->serialReady(img,1,2));
            command(mc,"function mpost:display/extra");
            Thread.sleep(2200);capture(mc,"extra");
            command(mc,"execute if entity @e[type=minecraft:text_display,tag=mpost_fixture]");
            command(mc,"function mpost:display/shrink");
            command(mc,"execute if entity @e[type=minecraft:text_display,tag=mpost_fixture]");
            for(int limit:new int[]{30,10}) {
                final var client=mc;
                mc.submit(()->{client.options.framerateLimit().set(limit);}).get();
                command(mc,"function mpost:start_display");
                Thread.sleep(1800);
                command(mc,"function mpost_qa:burst");
                Thread.sleep(4800);
                capture(mc,"burst-"+limit);
                System.out.println("MPOST_TEST fps="+mc.getFps()+" configured="+limit);
            }
            final var client=mc;
            mc.submit(()->{client.options.framerateLimit().set(30);}).get();
            command(mc,"function mpost:start_dense");
            Thread.sleep(3500);capture(mc,"dense-start");
            for(int i=0;i<56;i++) {
                Thread.sleep(3000);capture(mc,"dense-current");
                var frame=javax.imageio.ImageIO.read(ROOT.resolve("dense-current.png").toFile());
                int rgb=frame.getRGB(frame.getWidth()/10,frame.getHeight()/2);
                int b=frame.getRGB(frame.getWidth()/10,(int)(frame.getHeight()*0.61));
                if(((rgb>>16)&255)<60 && ((rgb>>8)&255)>150 && (rgb&255)>140 &&
                   ((b>>16)&255)<60 && ((b>>8)&255)>150 && (b&255)>140)break;
                // A zero serial after 15 seconds means no valid ingress packet.
                if(i==4 && (frame.getRGB((int)(frame.getWidth()*.06389), (int)(frame.getHeight()*.55))&255)<80)break;
            }
            multichannel(mc);
            command(mc,"function mpost:stop");
            command(mc,"function mpost:display/clear");
            Thread.sleep(500);capture(mc,"stop");
        } catch(Throwable error) {error.printStackTrace();}
        finally {if(mc!=null)mc.execute(mc::stop);}
    }
    // Create a new world from version/generation metadata only. Never open a template save.
    static void prepare(Path template,Path world) throws Exception {
        var original=NbtIo.readCompressed(template.resolve("level.dat"),NbtAccounter.unlimitedHeap())
                          .getCompoundOrEmpty("Data");
        var data=new CompoundTag();
        for(String key:new String[]{"DataVersion","Version","version","WorldGenSettings"})
            if(original.contains(key))data.put(key,original.get(key).copy());
        data.putString("LevelName","M-POST Runtime QA");
        data.putInt("GameType",1);
        data.putByte("Difficulty",(byte)0);
        data.putBoolean("allowCommands",true);
        var enabled=new ListTag();
        for(String name:new String[]{"vanilla","file/mpost_qa","file/M-POST-Commands-26.4.zip"})
            enabled.add(StringTag.valueOf(name));
        var packs=new CompoundTag();
        packs.put("Enabled",enabled); packs.put("Disabled",new ListTag());
        data.put("DataPacks",packs);
        var root=new CompoundTag();root.put("Data",data);
        NbtIo.writeCompressed(root,world.resolve("level.dat"));
        Path settings=Path.of("data/minecraft/world_gen_settings.dat");
        Files.createDirectories(world.resolve(settings).getParent());
        Files.copy(template.resolve(settings),world.resolve(settings));
    }
    public static void main(String[] args) throws Exception {
        if(args.length==3 && args[0].equals("--prepare")) {
            prepare(Path.of(args[1]),Path.of(args[2]));return;
        }
        var t=new Thread(MPostClientTest::run,"M-POST local test");t.setDaemon(true);t.start();Main.main(args);
    }
}
