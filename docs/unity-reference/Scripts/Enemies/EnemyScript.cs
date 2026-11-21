using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using Pathfinding;

public class EnemyScript : Actor
{
    public float attackDamage;
    public float expGain;
    public Transform attackPoint;
    public float attackRange = 0.3f;
    public LayerMask playerLayer;
    private GameObject player;
    bool canAttack = true;

    void Start()
    {
        maxHealth = level*20 + maxHealth;
        currentHealth = maxHealth;
        attackDamage = attackDamage+ level*10;
        expGain = level + level*10;
        

    }

    // Update is called once per frame
    void Update()
    {
        Debug.Log(canAttack);
        player = GameObject.FindGameObjectWithTag("Player");

       this.GetComponent<AIDestinationSetter>().target = player.transform;

        if (canAttack == false){
        StartCoroutine(enemyCanAttack());
        }else if (canAttack == true){
            EnemyAttack();    
        }
        
    }

    IEnumerator enemyCanAttack(){
        yield return new WaitForSeconds(2);
        canAttack = true;
        
    }


    void EnemyAttack(){
        Collider2D[] hitPlayer = Physics2D.OverlapCircleAll(attackPoint.position, attackRange, playerLayer);
        foreach (Collider2D player in hitPlayer)
        {
            player.GetComponent<PlayerScript>().TakeDamage(attackDamage);
            canAttack = false;
        }
        
        
    }

    public void TakeDamage(float damage){

        currentHealth -= damage;
        
        if (currentHealth <= 0){
            player.GetComponent<PlayerScript>().getSetExp = expGain;
            Die();
        }
    }
    

    void Die(){
        Debug.Log("Enemy Die");
    }

     void OnDrawGizmos() {
        if(attackPoint == null){
            return;
        }

        Gizmos.DrawWireSphere(attackPoint.position, attackRange);
    }

}
