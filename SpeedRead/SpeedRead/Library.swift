import Foundation

/// 앱에 들어 있는 연습용 글 (직접 쓴 글이에요)
enum Library {
    static let passages: [Passage] = [
        // MARK: - 초급
        Passage(
            id: "easy-market",
            title: "The Morning Market",
            koTitle: "아침 시장",
            level: .easy,
            text: """
            Every Saturday, Mina wakes up early and walks to the market with her mother. The market opens at six o'clock, and it is already busy when they arrive. Farmers bring fresh vegetables from their fields. There are red tomatoes, green cucumbers, and big orange pumpkins.

            Mina's favorite place is the fruit stand. An old man sells apples there. He always gives Mina a small apple for free and asks her about school. She tells him about her friends and her teachers.

            After they buy vegetables, Mina and her mother stop at a small bakery. The bread smells warm and sweet. Her mother buys a loaf of bread, and Mina chooses a cinnamon roll.

            They walk home slowly and carry the bags together. Mina thinks Saturday mornings are the best part of the week. The market is noisy and crowded, but it always makes her happy.
            """,
            questions: [
                Question(prompt: "When does Mina go to the market?", choices: ["Every Sunday", "Every Saturday", "Every Friday", "Every day after school"], answer: 1),
                Question(prompt: "What does the old man give Mina?", choices: ["A cinnamon roll", "A tomato", "A small apple", "A loaf of bread"], answer: 2),
                Question(prompt: "How does Mina feel about the market?", choices: ["It makes her happy.", "It is too noisy for her.", "She feels tired there.", "She is afraid of the crowd."], answer: 0),
            ]
        ),
        Passage(
            id: "easy-garden",
            title: "Grandpa's Garden",
            koTitle: "할아버지의 정원",
            level: .easy,
            text: """
            My grandfather has a small garden behind his house. In spring, he plants seeds in long, straight lines. He grows carrots, beans, lettuce, and sunflowers. The sunflowers are my favorite because they grow taller than me by the end of summer.

            Every morning, Grandpa waters the garden before breakfast. He says plants are like people. They need water, sunlight, and a little care every day. When I visit him, I help him pull weeds. It is hard work, and my hands get dirty, but I like it.

            One day, I found a tiny green bean on a plant. I was so excited that I ran to show Grandpa. He smiled and said, "You waited a long time for that. Good things take time."

            Now I have a small pot of beans on my own windowsill. I water it every day, just like Grandpa does.
            """,
            questions: [
                Question(prompt: "Why are sunflowers the writer's favorite?", choices: ["They smell sweet.", "They grow very tall.", "They are easy to grow.", "Grandpa likes them most."], answer: 1),
                Question(prompt: "When does Grandpa water the garden?", choices: ["In the evening", "After lunch", "Before breakfast", "Only on weekends"], answer: 2),
                Question(prompt: "What did Grandpa mean by \"Good things take time\"?", choices: ["Gardening is boring.", "The writer was too slow.", "Waiting patiently brings good results.", "Beans grow very fast."], answer: 2),
            ]
        ),
        Passage(
            id: "easy-rain",
            title: "A Rainy Day at School",
            koTitle: "비 오는 날의 학교",
            level: .easy,
            text: """
            On Tuesday, it rained all day. The students could not play outside during lunch break, so they stayed in the classroom. At first, everyone was a little bored. Some students looked out the window and watched the rain fall on the empty playground.

            Then our teacher, Mr. Park, had an idea. He brought out a box of old board games. Some of us played chess, and others built a tall tower with wooden blocks. My friend Jisu and I made a paper boat. We wanted to see if it could float.

            After school, the rain stopped. There was a big puddle near the gate. Jisu and I put our paper boat on the water. It floated for a few seconds, and then it slowly sank. We laughed and decided to make a stronger one next time.

            I usually like sunny days better, but that rainy Tuesday was a lot of fun.
            """,
            questions: [
                Question(prompt: "Why did the students stay in the classroom at lunch?", choices: ["They had a test.", "It was raining.", "The playground was closed for repairs.", "Mr. Park asked them to study."], answer: 1),
                Question(prompt: "What did the writer and Jisu make?", choices: ["A wooden tower", "A chess board", "A paper boat", "A paper plane"], answer: 2),
                Question(prompt: "What happened to the boat?", choices: ["It floated away.", "Jisu took it home.", "It sank after a few seconds.", "The wind blew it over the gate."], answer: 2),
            ]
        ),

        // MARK: - 중급
        Passage(
            id: "medium-sleep",
            title: "The Power of Sleep",
            koTitle: "잠의 힘",
            level: .medium,
            text: """
            Many students believe that staying up late to study is the best way to prepare for a test. However, scientists who study sleep suggest that this habit may do more harm than good. Sleep is not simply a time when the body rests. It is also a time when the brain is surprisingly busy.

            While we sleep, the brain sorts through the information we collected during the day. It strengthens important memories and lets less useful ones fade. In other words, sleep helps turn what we learned into knowledge we can actually use later. A student who studies for three hours and then sleeps well may remember more than a student who studies for five hours but gets very little sleep.

            Lack of sleep also affects mood and attention. Tired people often find it harder to focus, make more careless mistakes, and become irritated more easily. Over time, poor sleep can even weaken the body's ability to fight illness.

            Experts generally recommend that teenagers get around eight to ten hours of sleep each night. Simple habits can help: going to bed at the same time every day, putting phones away before bed, and avoiding caffeine in the evening. Good sleep, it turns out, is one of the most effective study tools there is.
            """,
            questions: [
                Question(prompt: "According to the passage, what does the brain do during sleep?", choices: ["It completely shuts down.", "It sorts information and strengthens memories.", "It forgets everything from the day.", "It only controls breathing."], answer: 1),
                Question(prompt: "Which is NOT mentioned as an effect of poor sleep?", choices: ["Difficulty focusing", "Becoming irritated easily", "Faster reading speed", "A weaker ability to fight illness"], answer: 2),
                Question(prompt: "What is the main idea of the passage?", choices: ["Students should study for five hours a day.", "Caffeine is harmful to teenagers.", "Good sleep is an important part of learning.", "Phones should be banned at school."], answer: 2),
            ]
        ),
        Passage(
            id: "medium-bridges",
            title: "How Bridges Stay Up",
            koTitle: "다리는 어떻게 버틸까",
            level: .medium,
            text: """
            Every day, millions of people cross bridges without thinking twice. Yet each bridge is the result of careful planning to manage two powerful forces: compression and tension. Compression is a pushing force that squeezes material together, while tension is a pulling force that stretches it apart. A successful bridge must handle both without bending or breaking.

            The simplest type is the beam bridge, which is basically a strong, flat structure resting on supports at each end. When a car drives across, the top of the beam is squeezed and the bottom is stretched. Because of this, beam bridges work best over short distances.

            Arch bridges take a different approach. Their curved shape carries weight outward along the arch and down into the ground at each end. Stone arch bridges built centuries ago are still standing today, which shows how effective this design can be.

            For very long distances, engineers often choose suspension bridges. In these designs, the road hangs from long steel cables. The cables are stretched over tall towers and anchored firmly into the ground. The cables are under enormous tension, while the towers are under compression.

            No matter the design, the goal is the same: to spread forces in a way that keeps the structure safe and steady for the people who depend on it.
            """,
            questions: [
                Question(prompt: "What is tension?", choices: ["A pushing force that squeezes material", "A pulling force that stretches material", "The weight of a car", "The shape of an arch"], answer: 1),
                Question(prompt: "Why do beam bridges work best over short distances?", choices: ["They are too heavy to build.", "They have no supports.", "The beam is squeezed on top and stretched on the bottom.", "They are made only of stone."], answer: 2),
                Question(prompt: "In a suspension bridge, what holds up the road?", choices: ["A curved stone arch", "Steel cables hanging from towers", "A single flat beam", "Wooden posts in the water"], answer: 1),
            ]
        ),
        Passage(
            id: "medium-octopus",
            title: "The Clever Octopus",
            koTitle: "똑똑한 문어",
            level: .medium,
            text: """
            When people think of intelligent animals, they often picture dolphins, chimpanzees, or dogs. But one of the most surprising thinkers in the animal kingdom lives at the bottom of the sea: the octopus.

            Octopuses have large brains for their body size, and much of their nervous system is actually located in their arms. This means each arm can sense, touch, and even taste things on its own while still working together with the rest of the body. An octopus can explore a small crack in a rock with one arm while watching for danger with its eyes.

            Researchers have observed octopuses solving puzzles in laboratories. Some have learned to open jars to reach food inside. Others have escaped from their tanks by squeezing through tiny gaps, since their soft bodies have no bones.

            Octopuses are also masters of disguise. Special cells in their skin allow them to change color and texture in a fraction of a second. They can blend into sand, rocks, or coral to hide from predators or surprise their prey.

            Despite these abilities, most octopuses live only a year or two. Scientists are still trying to understand how such a short-lived animal developed such a remarkable mind.
            """,
            questions: [
                Question(prompt: "Where is much of an octopus's nervous system located?", choices: ["In its eyes", "In its arms", "In its skin", "In its stomach"], answer: 1),
                Question(prompt: "How can an octopus escape through tiny gaps?", choices: ["It changes color.", "It has no bones.", "It uses tools.", "It is very small."], answer: 1),
                Question(prompt: "What puzzle do scientists still want to understand?", choices: ["Why octopuses live in the sea", "How octopuses change color", "How a short-lived animal became so intelligent", "Why octopuses like jars"], answer: 2),
            ]
        ),

        // MARK: - 고급
        Passage(
            id: "hard-attention",
            title: "Attention in the Digital Age",
            koTitle: "디지털 시대의 집중력",
            level: .hard,
            text: """
            The modern smartphone is a remarkable tool, offering instant access to information, entertainment, and nearly everyone we know. Yet many people have noticed an uncomfortable side effect: it has become harder to concentrate on a single task for an extended period of time. Reading a long article or finishing a chapter of a book can feel strangely difficult, even for those who once did so with ease.

            Part of the explanation lies in how digital platforms are designed. Many apps compete for our attention, and they are often built to encourage frequent checking. Notifications, endless feeds, and small rewards such as likes create a pattern in which we expect something new every few seconds. Over time, the mind may grow accustomed to this constant stimulation and begin to resist slower, deeper forms of thinking.

            Switching between tasks also carries a hidden cost. Each time we move our attention from one activity to another, the brain needs a moment to readjust. A student who checks messages while writing an essay may believe they are multitasking efficiently, but in reality they are repeatedly interrupting their own focus. The result is often slower work and more errors.

            Fortunately, attention is not fixed; it can be trained. Setting aside distraction-free periods, turning off nonessential notifications, and deliberately practicing sustained reading can gradually rebuild the ability to concentrate. The goal is not to reject technology entirely, but to use it intentionally rather than allowing it to dictate where our attention goes.
            """,
            questions: [
                Question(prompt: "What side effect of smartphones does the passage describe?", choices: ["Poor eyesight", "Difficulty concentrating for long periods", "Loss of friendships", "Slower internet connections"], answer: 1),
                Question(prompt: "According to the passage, what happens when we switch between tasks?", choices: ["We become more efficient.", "The brain needs time to readjust.", "We remember more information.", "Notifications stop."], answer: 1),
                Question(prompt: "What is the author's overall recommendation?", choices: ["Stop using technology completely.", "Buy a newer smartphone.", "Use technology intentionally and train attention.", "Only read printed books."], answer: 2),
            ]
        ),
        Passage(
            id: "hard-habits",
            title: "The Science of Habits",
            koTitle: "습관의 과학",
            level: .hard,
            text: """
            A surprisingly large portion of our daily behavior is not the result of careful decisions but of habits. From the way we brush our teeth to the route we take to school, many actions are performed almost automatically. Psychologists explain that habits develop because the brain is constantly looking for ways to save effort. Once a behavior has been repeated often enough in the same situation, it no longer requires much conscious thought.

            Researchers often describe a habit as a loop made up of three parts. First, there is a cue, a signal that triggers the behavior, such as a particular time of day or a feeling of boredom. Next comes the routine, which is the behavior itself. Finally, there is the reward, a pleasant result that makes the brain more likely to repeat the loop in the future.

            Understanding this loop can be useful for anyone who wants to change their behavior. Rather than relying on willpower alone, which tends to weaken when we are tired or stressed, a person can redesign the cue or the reward. For example, someone who wants to read more might place a book on their pillow each morning, creating a clear cue for reading before sleep.

            Building a new habit rarely happens overnight. Estimates of how long it takes vary widely from person to person and from habit to habit. What matters most is consistency: small actions, repeated regularly, eventually become a natural part of who we are.
            """,
            questions: [
                Question(prompt: "Why do habits develop, according to psychologists?", choices: ["The brain tries to save effort.", "People enjoy making decisions.", "Willpower becomes stronger with age.", "Rewards are always large."], answer: 0),
                Question(prompt: "Which is the correct order of the habit loop?", choices: ["Reward → routine → cue", "Routine → cue → reward", "Cue → routine → reward", "Cue → reward → routine"], answer: 2),
                Question(prompt: "In the example, what is the book on the pillow?", choices: ["A reward", "A cue", "A routine", "A punishment"], answer: 1),
            ]
        ),
        Passage(
            id: "hard-fungi",
            title: "The Hidden Network Beneath the Forest",
            koTitle: "숲 아래 숨은 네트워크",
            level: .hard,
            text: """
            Walking through a forest, it is easy to assume that each tree stands alone, competing with its neighbors for sunlight, water, and nutrients. Beneath the soil, however, many trees are connected by an extensive network of fungal threads. These fine filaments, far thinner than a human hair, wrap around and sometimes grow into plant roots, forming partnerships known as mycorrhizae.

            The relationship is generally considered beneficial to both sides. The fungi are skilled at absorbing water and minerals such as phosphorus from the soil, and they pass some of these resources to the plants. In return, the plants supply the fungi with sugars produced through photosynthesis, which fungi cannot make on their own. This exchange has existed for hundreds of millions of years and may even have helped early plants survive on land.

            Some researchers have suggested that these networks allow trees to share resources with one another or to send chemical signals, leading to popular descriptions of a "wood wide web." This idea has captured the public imagination, but scientists continue to debate how much material actually moves between trees and how significant such transfers are in real forests.

            What is clear is that fungi play an essential role in healthy ecosystems. They help recycle nutrients, support plant growth, and contribute to the structure of the soil. As scientists learn more, these largely invisible organisms are increasingly recognized as a key part of how forests function.
            """,
            questions: [
                Question(prompt: "What do plants give to the fungi?", choices: ["Water", "Phosphorus", "Sugars from photosynthesis", "Sunlight"], answer: 2),
                Question(prompt: "What is the scientists' view of the \"wood wide web\" idea?", choices: ["It has been completely proven.", "It is still being debated.", "It has been shown to be false.", "No scientist has studied it."], answer: 1),
                Question(prompt: "Which statement best summarizes the passage?", choices: ["Trees always compete and never cooperate.", "Fungi are harmful to forests.", "Fungal networks are an important, partly understood part of forests.", "Mycorrhizae appeared only recently."], answer: 2),
            ]
        ),
    ]
}
