using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class PlayerScript : Actor
{
    
    float exp;
    
    void Start()
    {
        level = 1;
        maxHealth = 100;
        currentHealth = maxHealth;
    }

    // Update is called once per frame
    void Update()
    {
        levelUp();
    }

    public void levelUp(){
        if (exp == level*100){
            level++;
            exp = 0;
            maxHealth = level*50 + maxHealth;
        }

    }
    
    public void TakeDamage(float damage){

        currentHealth -= damage;
        
        if (currentHealth <= 0){
           Die();
        }
    }


    void Die(){
        Destroy(this);
    }

    public float getSetExp{
        get
        {
            return exp;
        }
        set
        {
            exp = value;
        }
        
    }
    public float getLevel(){
    return level;
    }


}
